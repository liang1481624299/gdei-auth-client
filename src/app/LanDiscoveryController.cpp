// src/app/LanDiscoveryController.cpp
// 内网发现控制器实现 / LAN discovery controller implementation.
#include "app/LanDiscoveryController.hpp"

#include <QCryptographicHash>
#include <QDateTime>
#include <QHostAddress>
#include <QMessageAuthenticationCode>
#include <QVariantMap>

#include <algorithm>

#include "core/Logger.hpp"

namespace gdei {
namespace {

// 运行时长按「天/小时/分钟」压缩成一行 / Compress uptime into one readable line.
QString formatUptime(qint64 seconds) {
    if (seconds < 0)
        return {};
    if (seconds < 60)
        return QStringLiteral("%1s").arg(seconds);
    const qint64 minutes = seconds / 60;
    if (minutes < 60)
        return QStringLiteral("%1m").arg(minutes);
    const qint64 hours = minutes / 60;
    if (hours < 24)
        return QStringLiteral("%1h %2m").arg(hours).arg(minutes % 60);
    return QStringLiteral("%1d %2h").arg(hours / 24).arg(hours % 24);
}

} // namespace

LanDiscoveryController::LanDiscoveryController(Logger* logger, QObject* parent)
    : QObject(parent), m_logger(logger) {
    // 设备变动先做短延迟合并，避免一次组播应答触发大批列表刷新。
    // Coalesce device churn so one multicast answer does not rebuild the list repeatedly.
    m_rebuildTimer.setSingleShot(true);
    m_rebuildTimer.setInterval(120);
    connect(&m_rebuildTimer, &QTimer::timeout, this, &LanDiscoveryController::rebuild);

    connect(&m_engine, &LanDiscovery::deviceAdded, this,
            [this](const LanDevice&) { scheduleRebuild(); });
    connect(&m_engine, &LanDiscovery::deviceChanged, this,
            [this](const LanDevice&) { scheduleRebuild(); });
    connect(&m_engine, &LanDiscovery::deviceRemoved, this,
            [this](const QString&) { scheduleRebuild(); });
    connect(&m_engine, &LanDiscovery::runningChanged, this,
            &LanDiscoveryController::runningChanged);
    connect(&m_engine, &LanDiscovery::channelChanged, this,
            &LanDiscoveryController::channelChanged);
    connect(&m_engine, &LanDiscovery::localAddressChanged, this,
            &LanDiscoveryController::channelChanged);
    connect(&m_engine, &LanDiscovery::logMessage, this, [this](const QString& line) {
        if (m_logger)
            m_logger->info(line);
    });
}

bool LanDiscoveryController::running() const {
    return m_engine.isRunning();
}

bool LanDiscoveryController::portalChannelActive() const {
    return m_engine.preAuthChannelActive();
}

QString LanDiscoveryController::portalChannelError() const {
    return m_engine.preAuthChannelError();
}

QString LanDiscoveryController::localAddress() const {
    return m_engine.localAddressSummary();
}

QString LanDiscoveryController::localDeviceId() const {
    return m_engine.localDeviceId();
}

int LanDiscoveryController::heartbeatIntervalSec() const {
    return LanDiscovery::Config{}.heartbeatIntervalMs / 1000;
}

int LanDiscoveryController::deviceTimeoutSec() const {
    return LanDiscovery::Config{}.deviceTimeoutMs / 1000;
}

void LanDiscoveryController::setFilterMode(int mode) {
    if (mode < FilterAll || mode > FilterUntrusted || mode == m_filterMode)
        return;
    m_filterMode = mode;
    emit filterModeChanged();
    rebuild();
}

void LanDiscoveryController::start() {
    if (m_engine.isRunning())
        return;
    LanDiscovery::Config cfg = m_engine.config();
    // 反向 DNS 依赖校园 DNS 的 PTR 记录，多数场景为空，默认关闭以省流量。
    // Reverse DNS depends on campus PTR records; off by default.
    cfg.enableReverseDns = false;
    // 昵称与账号指纹来自应用侧状态，启动时一次性灌入引擎配置。
    // Nickname and account tag come from the app layer; seed them at start.
    cfg.nickname = m_nickname;
    cfg.accountTag = m_accountTag;
    m_engine.configure(cfg);
    m_engine.start();
    scheduleRebuild();
}

void LanDiscoveryController::setNickname(const QString& nickname) {
    const QString trimmed = nickname.trimmed().left(32);
    if (m_nickname == trimmed)
        return;
    m_nickname = trimmed;
    if (m_engine.isRunning()) {
        m_engine.setNickname(trimmed);
    } else {
        LanDiscovery::Config cfg = m_engine.config();
        cfg.nickname = trimmed;
        m_engine.configure(cfg);
    }
    emit nicknameChanged();
}

void LanDiscoveryController::setAccount(const QString& account, const QString& password) {
    const QString id = account.trimmed();
    if (id.isEmpty() || password.isEmpty()) {
        clearAccount();
        return;
    }
    // 账号指纹 = HMAC-SHA256(学号, 口令)：双方自己的设备都算得出，陌生人无口令算不出。
    // Tag = HMAC-SHA256(student-id, password): computable on your own devices only.
    const QByteArray tag =
        QMessageAuthenticationCode::hash(id.toUtf8(), password.toUtf8(),
                                         QCryptographicHash::Sha256)
            .toHex()
            .left(16);
    applyAccountTag(QString::fromLatin1(tag));
}

void LanDiscoveryController::clearAccount() {
    applyAccountTag(QString());
}

void LanDiscoveryController::applyAccountTag(const QString& tag) {
    if (m_accountTag == tag)
        return;
    m_accountTag = tag;
    if (m_engine.isRunning()) {
        m_engine.setAccountTag(tag);
    } else {
        LanDiscovery::Config cfg = m_engine.config();
        cfg.accountTag = tag;
        m_engine.configure(cfg);
    }
    emit accountTagChanged();
}

void LanDiscoveryController::stop() {
    m_engine.stop();
    scheduleRebuild();
}

void LanDiscoveryController::toggle() {
    if (m_engine.isRunning())
        stop();
    else
        start();
}

void LanDiscoveryController::restart() {
    stop();
    start();
}

bool LanDiscoveryController::isTrusted(const QString& ip) const {
    for (const LanDevice& device : m_raw) {
        if (device.ip == ip)
            return device.trusted;
    }
    return false;
}

int LanDiscoveryController::ipOrder(const QString& ip) {
    const QHostAddress address(ip);
    if (address.protocol() != QAbstractSocket::IPv4Protocol)
        return 0x7FFFFFFF;
    return static_cast<int>(address.toIPv4Address() & 0x7FFFFFFF);
}

void LanDiscoveryController::scheduleRebuild() {
    if (!m_rebuildTimer.isActive())
        m_rebuildTimer.start();
}

void LanDiscoveryController::rebuild() {
    m_raw = m_engine.devices();

    // 排序：在线优先 → 可信优先 → IP 升序。
    // Sort: online first, then trusted, then IP ascending.
    std::sort(m_raw.begin(), m_raw.end(), [](const LanDevice& a, const LanDevice& b) {
        if (a.online != b.online)
            return a.online;
        if (a.trusted != b.trusted)
            return a.trusted;
        return ipOrder(a.ip) < ipOrder(b.ip);
    });

    m_totalCount = m_raw.size();
    m_trustedCount = 0;
    for (const LanDevice& device : m_raw) {
        if (device.trusted)
            ++m_trustedCount;
    }
    m_untrustedCount = m_totalCount - m_trustedCount;

    QVariantList rows;
    rows.reserve(m_raw.size());
    for (const LanDevice& device : m_raw) {
        if (m_filterMode == FilterTrusted && !device.trusted)
            continue;
        if (m_filterMode == FilterUntrusted && device.trusted)
            continue;

        QVariantMap row;
        row.insert(QStringLiteral("ip"), device.ip);
        row.insert(QStringLiteral("name"), device.hasName() ? device.displayName
                                                            : QStringLiteral("未知"));
        row.insert(QStringLiteral("hasName"), device.hasName());
        row.insert(QStringLiteral("mac"), device.mac);
        row.insert(QStringLiteral("hostname"), device.hostname);
        row.insert(QStringLiteral("nickname"), device.nickname);
        row.insert(QStringLiteral("deviceId"), device.deviceId);
        row.insert(QStringLiteral("classId"), device.classId);
        row.insert(QStringLiteral("model"), device.model);
        row.insert(QStringLiteral("services"), device.services.join(QLatin1Char(',')));
        row.insert(QStringLiteral("sources"), device.sources.join(QLatin1Char(',')));
        row.insert(QStringLiteral("online"), device.online);
        row.insert(QStringLiteral("trusted"), device.trusted);
        row.insert(QStringLiteral("self"), device.self);
        // 账号归属：这台是不是用「我」的账号登录的设备（自述，未签名）。
        // Same-account ownership claim (self-declared, unsigned).
        row.insert(QStringLiteral("accountOwned"), device.accountOwned);
        // ── 补充档案 / Extra profile ──
        row.insert(QStringLiteral("vendor"), device.vendor);
        row.insert(QStringLiteral("workgroup"), device.workgroup);
        row.insert(QStringLiteral("nbNames"), device.nbNames.join(QLatin1Char(' ')));
        row.insert(QStringLiteral("openServices"), device.openServices);
        row.insert(QStringLiteral("portsText"), device.openServices.join(QStringLiteral(" · ")));
        row.insert(QStringLiteral("httpServer"), device.httpServer);
        row.insert(QStringLiteral("httpTitle"), device.httpTitle);
        row.insert(QStringLiteral("tlsCn"), device.tlsCn);
        // 对端自报（仅本 App 节点）/ peer self-report, GDEI peers only.
        row.insert(QStringLiteral("peerOs"), device.peerOs);
        row.insert(QStringLiteral("peerArch"), device.peerArch);
        row.insert(QStringLiteral("appVersion"), device.appVersion);
        row.insert(QStringLiteral("peerMacs"), device.peerMacs.join(QStringLiteral(", ")));
        row.insert(QStringLiteral("peerIfaces"), device.peerIfaces);
        row.insert(QStringLiteral("capabilities"), device.capabilities);
        row.insert(QStringLiteral("sshBanner"), device.sshBanner);
        row.insert(QStringLiteral("uptimeText"), formatUptime(device.peerUptimeSec));
        row.insert(QStringLiteral("ssdpServer"), device.ssdpServer);
        row.insert(QStringLiteral("ssdpLocation"), device.ssdpLocation);
        row.insert(QStringLiteral("ssdpModel"), device.ssdpModel);
        row.insert(QStringLiteral("ssdpManufacturer"), device.ssdpManufacturer);
        row.insert(QStringLiteral("osGuess"), device.osGuess);
        row.insert(QStringLiteral("isGateway"), device.isGateway);
        row.insert(QStringLiteral("profiled"), device.profiled);
        row.insert(QStringLiteral("firstSeen"),
                   device.firstSeen.toString(QStringLiteral("yyyy-MM-dd HH:mm")));
        row.insert(QStringLiteral("lastSeen"),
                   device.lastSeen.toString(QStringLiteral("HH:mm:ss")));
        rows.append(row);
    }

    m_devices = rows;
    emit devicesChanged();
    emit countsChanged();
}

} // namespace gdei
