// src/app/DeviceMergeController.cpp
// 三路合并实现 / Three-way merge implementation.
#include "app/DeviceMergeController.hpp"

// 直接引用引擎与控制器类型：合并需要原始 LanDevice 字段（含网卡 MAC 列表）。
// Uses the raw LanDevice fields (including the NIC MAC list) for matching.
#include "app/DeviceController.hpp"
#include "app/LanDiscoveryController.hpp"
#include "core/LanAssetStore.hpp"
#include "net/LanDiscovery.hpp"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QHash>
#include <QHostAddress>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSet>
#include <QStandardPaths>
#include <QVariantMap>

namespace gdei {

namespace {

// 合并去抖：发现引擎一次扫描会连续发很多 deviceChanged。
// Debounce: a single sweep fires many deviceChanged signals.
constexpr int kRebuildDebounceMs = 200;

QString normalizedIp(const QString& ip) {
    const QHostAddress addr(ip);
    return addr.isNull() ? ip.trimmed().toLower() : addr.toString().toLower();
}

} // namespace

DeviceMergeController::DeviceMergeController(DeviceController* portal,
                                             LanDiscoveryController* lan,
                                             LanAssetStore* store, QObject* parent)
    : QObject(parent), m_portal(portal), m_lan(lan), m_store(store) {
    m_timer = new QTimer(this);
    m_timer->setSingleShot(true);
    m_timer->setInterval(kRebuildDebounceMs);
    connect(m_timer, &QTimer::timeout, this, &DeviceMergeController::rebuild);

    connect(m_portal, &DeviceController::devicesChanged,
            this, &DeviceMergeController::schedule);
    connect(m_portal, &DeviceController::authenticatedChanged,
            this, &DeviceMergeController::schedule);
    connect(m_lan, &LanDiscoveryController::devicesChanged,
            this, &DeviceMergeController::schedule);
    connect(m_lan, &LanDiscoveryController::accountTagChanged,
            this, &DeviceMergeController::schedule);
    connect(m_store, &LanAssetStore::changed,
            this, &DeviceMergeController::schedule);
}

void DeviceMergeController::refresh() {
    m_timer->stop();
    rebuild();
    emit devicesChanged();
    emit countsChanged();
}

bool DeviceMergeController::forgetDevice(const QString& mac) {
    return m_store->remove(mac);
}

QString DeviceMergeController::exportJson() const {
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation);
    if (dir.isEmpty())
        return QString();
    QDir().mkpath(dir);
    const QString path = QDir(dir).filePath(
        QStringLiteral("gdei-devices-%1.json")
            .arg(QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd-HHmmss"))));
    QJsonArray array;
    for (const QVariant& entry : m_rows)
        array.append(QJsonObject::fromVariantMap(entry.toMap()));
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return QString();
    file.write(QJsonDocument(array).toJson(QJsonDocument::Indented));
    file.close();
    return path;
}

void DeviceMergeController::schedule() {
    // 合并过程中的台账回写会再次触发 changed，这里屏蔽自触发。
    // Upserts inside rebuild re-emit store::changed; swallow that self-trigger.
    if (m_inRebuild)
        return;
    if (!m_timer->isActive())
        m_timer->start();
}

void DeviceMergeController::rebuild() {
    m_inRebuild = true;

    // 1) 局域网快照：按归一化 MAC 与 IP 建索引（快照按值保存，索引存下标，避免悬垂指针）。
    //    LAN snapshot indexed by normalised MAC and IP; indices, not pointers.
    const QList<LanDevice> lanDevices = m_lan->rawDevices();
    QHash<QString, int> byMac;
    QHash<QString, int> byIp;
    for (int i = 0; i < lanDevices.size(); ++i) {
        const LanDevice& dev = lanDevices.at(i);
        const QString macKey = LanAssetStore::normalizeMac(dev.mac);
        if (!macKey.isEmpty() && !byMac.contains(macKey))
            byMac.insert(macKey, i);
        for (const QString& extra : dev.peerMacs) {
            const QString key = LanAssetStore::normalizeMac(extra);
            if (!key.isEmpty() && !byMac.contains(key))
                byMac.insert(key, i);
        }
        const QString ipKey = normalizedIp(dev.ip);
        if (!ipKey.isEmpty() && !byIp.contains(ipKey))
            byIp.insert(ipKey, i);
    }

    QVariantList rows;
    QVariantList onlineRows;
    int matched = 0;
    int history = 0;
    int online = 0;

    for (const QVariant& entry : m_portal->devices()) {
        const QVariantMap portalRow = entry.toMap();
        QVariantMap row = portalRow;

        const QString portalMac = portalRow.value(QStringLiteral("mac")).toString();
        const QString macKey = LanAssetStore::normalizeMac(portalMac);
        const QString ipKey = normalizedIp(portalRow.value(QStringLiteral("ip")).toString());

        // 2) 定位局域网实体：MAC 精确优先，同网段 IP 兜底（门户扣留 IP 时无此步）。
        //    Locate the LAN entity: exact MAC first, same-subnet IP as fallback.
        int lanIndex = -1;
        if (!macKey.isEmpty())
            lanIndex = byMac.value(macKey, -1);
        if (lanIndex < 0 && !ipKey.isEmpty())
            lanIndex = byIp.value(ipKey, -1);
        const LanDevice* dev = lanIndex >= 0 ? &lanDevices.at(lanIndex) : nullptr;

        // 3) 台账记忆（离线设备只剩这一条来源）。
        //    Ledger memory: the only source left once the device goes offline.
        const QVariantMap asset = m_store->find(macKey);
        const QString historyName = asset.value(QStringLiteral("name")).toString();
        const QString lanName = dev ? dev->displayName.trimmed() : QString();
        const QString hasLanName = (dev && dev->hasName()) ? lanName : QString();

        // 名字优先级：局域网实时名 > 台账历史名 > 门户设备类型（可能就是空）。
        // Name priority: live LAN name > ledger name > portal device type.
        QString name;
        QString nameSource;
        if (!hasLanName.isEmpty()) {
            name = hasLanName;
            nameSource = QStringLiteral("lan");
        } else if (!historyName.isEmpty()) {
            name = historyName;
            nameSource = QStringLiteral("history");
            ++history;
        } else {
            name = portalRow.value(QStringLiteral("deviceType")).toString().trimmed();
            nameSource = name.isEmpty() ? QString() : QStringLiteral("portal");
        }

        const bool verified = dev && dev->trusted;
        const bool owned = dev ? dev->accountOwned
                               : asset.value(QStringLiteral("accountOwned")).toBool();
        if (verified)
            ++matched;
        if (dev && dev->online)
            ++online;

        // 4) 回写台账：只要这次拿到了名字或厂商，就记下来给下次登录用。
        //    Write back so the next sign-in already knows this machine.
        if (dev) {
            const QString assetMac = !macKey.isEmpty() ? macKey
                                   : LanAssetStore::normalizeMac(dev->mac);
            if (!assetMac.isEmpty()) {
                LanAsset fresh;
                fresh.mac = assetMac;
                fresh.ip = dev->ip;
                fresh.name = hasLanName;
                fresh.hostname = dev->hostname;
                fresh.vendor = dev->vendor;
                fresh.peerOs = dev->peerOs;
                fresh.accountOwned = dev->accountOwned;
                fresh.lastSeen = dev->lastSeen;
                m_store->upsert(fresh);
            }
        }

        // 5) 输出给 QML 的扁平行：门户原始键全部保留，附加合并结果。
        //    Flat row for QML: keep every portal key, append merged results.
        // 门户对已绑定设备常常不回 IP，这里用发现到的地址补齐。
        // The portal omits the IP for bound devices; fill it from discovery.
        if (portalRow.value(QStringLiteral("ip")).toString().isEmpty() && dev)
            row.insert(QStringLiteral("ip"), dev->ip);
        row.insert(QStringLiteral("name"), name);
        row.insert(QStringLiteral("nameSource"), nameSource);
        row.insert(QStringLiteral("verified"), verified);
        row.insert(QStringLiteral("accountOwned"), owned);
        row.insert(QStringLiteral("online"), dev ? dev->online : false);
        row.insert(QStringLiteral("lanKnown"), dev != nullptr);
        row.insert(QStringLiteral("hostname"), dev ? dev->hostname : asset.value(QStringLiteral("hostname")));
        row.insert(QStringLiteral("vendor"), dev ? dev->vendor : asset.value(QStringLiteral("vendor")));
        row.insert(QStringLiteral("peerOs"), dev ? dev->peerOs : asset.value(QStringLiteral("peerOs")));
        row.insert(QStringLiteral("lastSeen"), dev ? dev->lastSeen : QDateTime());
        rows << row;
        if (row.value(QStringLiteral("category")).toString() == QLatin1String("online"))
            onlineRows << row;
    }

    m_rows = rows;
    m_onlineRows = onlineRows;
    m_inRebuild = false;

    const bool countsDiffer = (matched != m_matched) || (history != m_history)
                              || (online != m_online);
    m_matched = matched;
    m_history = history;
    m_online = online;

    emit devicesChanged();
    if (countsDiffer)
        emit countsChanged();
}

} // namespace gdei
