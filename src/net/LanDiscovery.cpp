// src/net/LanDiscovery.cpp
// 内网发现引擎实现 / LAN discovery engine implementation.
// 三通道说明见 LanDiscovery.hpp。/ See the header for the three channels.
#if defined(_WIN32)
// SDK 头置顶：winsock2 先于 windows 包装头，再引 iphlpapi。
// MSVC 下 MIB 头(ifmib/nldef/iprtrmib/ipifcons)依赖 windows.h 基础类型，
// 缺这一步会在 MIB 结构体字段上报 C3646/C2143/C2159。
// SDK headers first: winsock2 before the windows wrapper, then iphlpapi;
// the MIB headers rely on base types from windows.h under MSVC.
#include <winsock2.h>
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <qt_windows.h>
#include <iphlpapi.h>
#endif

#include "net/LanDiscovery.hpp"

#include <QCryptographicHash>
#include <QCoreApplication>
#include <QDateTime>
#include <QDnsLookup>
#include <QNetworkDatagram>
#include <QNetworkInterface>
#include <QSysInfo>
#include <QTimer>
#include <QUdpSocket>

#include "net/DnsCodec.hpp"
#include "net/NeighborCache.hpp"
#include "net/NetbiosName.hpp"
#include "net/OuiDatabase.hpp"
#include "net/SsdpProbe.hpp"

#if !defined(Q_OS_WIN)
#include <netinet/in.h>
#include <sys/socket.h>
#endif

namespace gdei {
namespace {

const QHostAddress kMdnsGroup(QStringLiteral("224.0.0.251"));
const QHostAddress kLimitedBroadcast(QStringLiteral("255.255.255.255"));

// 我方 mDNS 服务类型 / Our mDNS service type.
const QString kGdeiService = QStringLiteral("_gdei._udp.local");
// Portal 前探测的域名后缀 / Probe domain suffix used on UDP 53.
const QString kPortalProbeSuffix = QStringLiteral(".gdei.local");

// 打开 SO_BROADCAST，否则 255.255.255.255 会被内核拒绝 / Required for broadcast sends.
bool enableBroadcastOption(QUdpSocket* socket) {
    if (!socket)
        return false;
#if defined(Q_OS_WIN)
    SOCKET handle = static_cast<SOCKET>(socket->socketDescriptor());
    const int on = 1;
    return ::setsockopt(handle, SOL_SOCKET, SO_BROADCAST,
                        reinterpret_cast<const char*>(&on), sizeof(on)) == 0;
#else
    const int fd = static_cast<int>(socket->socketDescriptor());
    const int on = 1;
    return ::setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &on, sizeof(on)) == 0;
#endif
}

// VPN / 隧道类网卡名称：这些网段严禁参与发现、广播与传输（项目边界规则 1）。
// VPN / tunnel NIC name patterns: such segments must never join discovery (boundary rule 1).
bool isTunnelInterfaceName(const QString& humanName) {
    const QString lower = humanName.toLower();
    static const QStringList kTunnelKeys = {
        QStringLiteral("tailscale"), QStringLiteral("wireguard"), QStringLiteral("openvpn"),
        QStringLiteral("zerotier"), QStringLiteral("vpn"), QStringLiteral("tun"),
        QStringLiteral("tap"), QStringLiteral("ppp")
    };
    for (const QString& key : kTunnelKeys) {
        if (lower.contains(key))
            return true;
    }
    return false;
}

// 可用于点对点通信的单播 IPv4 / Usable unicast IPv4?
// UPnP 的 friendlyName 有时填的是「设备类型」而不是设备名（如 MiniUPnPd 的
// WANConnectionDevice / UPNP IGD），这类串不能拿来当设备名。
// UPnP friendlyName sometimes holds a device *class* instead of a real name.
bool isGenericUpnpName(const QString& value) {
    const QString lower = value.toLower().trimmed();
    if (lower.isEmpty())
        return true;
    static const QStringList generic = {
        QStringLiteral("device"), QStringLiteral("igd"),
        QStringLiteral("internet gateway"), QStringLiteral("internetgateway"),
        QStringLiteral("mediaserver"), QStringLiteral("contentdirectory"),
        QStringLiteral("connectionmanager"), QStringLiteral("layer3forwarding"),
        QStringLiteral("wan"), QStringLiteral("lan"), QStringLiteral("upnp"),
        QStringLiteral("router"), QStringLiteral("媒体服务器"), QStringLiteral("路由器")
    };
    for (const QString& token : generic) {
        if (lower.contains(token))
            return true;
    }
    return false;
}

bool isUnicastIpv4(const QHostAddress& addr) {    if (addr.isNull() || addr.protocol() != QAbstractSocket::IPv4Protocol)
        return false;
    const quint32 ip = addr.toIPv4Address();
    if (ip == 0)
        return false;
    if ((ip >> 24) >= 224) // 组播与保留段 / Multicast and reserved.
        return false;
    if ((ip >> 24) == 127) // 回环 / Loopback.
        return false;
    return true;
}

// 去掉会破坏 key=value 的字符 / Strip characters that break the key=value wire format.
// maxLen 为字段上限：网卡清单等复合字段需要比单值字段更宽。
// maxLen bounds each field; composite fields such as the NIC list need more room.
QString cleanField(const QString& value, int maxLen = 96) {
    QString out = value;
    out.remove(QLatin1Char(';'));
    out.remove(QLatin1Char('='));
    out.remove(QLatin1Char('\n'));
    out.remove(QLatin1Char('\r'));
    out.remove(QLatin1Char('\t'));
    return out.left(maxLen);
}

// 按机器指纹推导设备 ID：无文件、无数据库 / Derive device id without any storage.
QString deriveDeviceId() {
    QByteArray seed = QSysInfo::machineUniqueId();
    if (seed.isEmpty())
        seed = QSysInfo::machineHostName().toUtf8()
               + QByteArray::number(QDateTime::currentMSecsSinceEpoch());
    const QByteArray digest =
        QCryptographicHash::hash(seed + "::gdei-device", QCryptographicHash::Sha256).toHex();
    return QString::fromLatin1(digest.left(32));
}

QString reverseArpaName(const QString& ip) {
    const QStringList octets = ip.split(QLatin1Char('.'));
    if (octets.size() != 4)
        return {};
    return QStringLiteral("%1.%2.%3.%4.in-addr.arpa")
        .arg(octets.at(3), octets.at(2), octets.at(1), octets.at(0));
}

} // namespace

LanDiscovery::LanDiscovery(QObject* parent)
    : QObject(parent) {
    m_flushTimer.setSingleShot(true);
    m_flushTimer.setInterval(0);
    connect(&m_flushTimer, &QTimer::timeout, this, &LanDiscovery::flushChanges);

    m_sweepTimer.setInterval(10000);
    connect(&m_sweepTimer, &QTimer::timeout, this, &LanDiscovery::sweepDevices);

    m_neighborTimer.setInterval(15000);
    connect(&m_neighborTimer, &QTimer::timeout, this, &LanDiscovery::pollNeighbors);

    m_probeTimer.setInterval(60000);
    connect(&m_probeTimer, &QTimer::timeout, this, &LanDiscovery::probeUnknownNames);

    m_mdnsTimer.setInterval(45000);
    connect(&m_mdnsTimer, &QTimer::timeout, this, &LanDiscovery::queryMdns);

    m_ptrTimer.setInterval(250);
    connect(&m_ptrTimer, &QTimer::timeout, this, &LanDiscovery::pumpReverseDns);

    // 端口探测与 UPnP 描述：只作用于已发现主机。
    // Port probe and UPnP description: applied to already-discovered hosts only.
    m_serviceProbe = new ServiceProbe(this);
    connect(m_serviceProbe, &ServiceProbe::finished, this, &LanDiscovery::onServiceFinished);

    m_ssdpProbe = new SsdpProbe(this);
    connect(m_ssdpProbe, &SsdpProbe::found, this, &LanDiscovery::onSsdpFound);
    connect(m_ssdpProbe, &SsdpProbe::described, this, &LanDiscovery::onSsdpDescribed);
    connect(&m_ssdpTimer, &QTimer::timeout, this, [this] {
        if (m_running && m_cfg.enableSsdp)
            m_ssdpProbe->discover();
    });
}

LanDiscovery::~LanDiscovery() {
    stop();
}

void LanDiscovery::configure(const Config& cfg) {
    if (m_running)
        return; // 运行中不允许改配置，避免半新半旧状态 / Ignore while running.
    m_cfg = cfg;
}

void LanDiscovery::setNickname(const QString& nickname) {
    m_cfg.nickname = nickname;
    if (m_running) {
        sendHeartbeat();
        queryMdns();
    }
}

void LanDiscovery::setClassId(const QString& classId) {
    m_cfg.classId = classId;
    if (m_running) {
        sendHeartbeat();
        queryMdns();
    }
}

void LanDiscovery::setAccountTag(const QString& tag) {
    const QString cleaned = tag.trimmed().left(32);
    if (m_cfg.accountTag == cleaned)
        return;
    m_cfg.accountTag = cleaned;
    // 指纹变化会影响归属判定：重播一次身份，让对端尽快看到新标签。
    // A tag change flips grouping, so rebroadcast immediately.
    if (m_running) {
        sendHeartbeat();
        queryMdns();
    }
}

bool LanDiscovery::start() {
    if (m_running)
        return true;

    if (m_cfg.deviceId.trimmed().isEmpty())
        m_cfg.deviceId = deriveDeviceId();
    if (m_cfg.hostName.trimmed().isEmpty())
        m_cfg.hostName = QSysInfo::machineHostName();
    if (m_cfg.hostName.trimmed().isEmpty())
        m_cfg.hostName = QStringLiteral("gdei-host");

    m_startMsec = QDateTime::currentMSecsSinceEpoch();

    refreshLocalInterfaces();

    bool allOk = true;
    if (m_cfg.enableMdns)
        allOk = setupMdns() && allOk;
    if (m_cfg.enableHeartbeat)
        allOk = setupHeartbeat() && allOk;
    // UDP53 绑不上属于降级，不算启动失败 / A failed port-53 bind is a degradation, not a failure.
    if (m_cfg.enablePortalChannel)
        setupPortalChannel();
    if (m_cfg.enableNbns || m_cfg.enableReverseDns)
        setupProbeSocket();

    if (m_cfg.enableArpTable)
        pollNeighbors();

    if (m_cfg.enableHeartbeat) {
        m_heartbeatTimer.setInterval(qMax(5000, m_cfg.heartbeatIntervalMs));
        m_heartbeatTimer.start();
    }
    if (m_cfg.enableMdns)
        m_mdnsTimer.start();
    if (m_cfg.enableArpTable)
        m_neighborTimer.start();
    if (m_cfg.enableNbns)
        m_probeTimer.start();
    m_sweepTimer.start();

    // 档案增强：网关识别 + UPnP 一轮 + 端口探测排队。
    // Enrichment: gateway detection, one UPnP round, then queue port probes.
    refreshGateway();
    if (m_cfg.enableSsdp) {
        m_ssdpTimer.setInterval(qMax(20000, m_cfg.ssdpIntervalMs));
        m_ssdpTimer.start();
        m_ssdpProbe->discover();
    }

    m_running = true;
    emit runningChanged();

    // 立即广播一次，3 秒后再补一次 mDNS，缩短首次发现延迟。
    QTimer::singleShot(0, this, [this]() {
        if (!m_running)
            return;
        sendHeartbeat();
        queryMdns();
    });
    QTimer::singleShot(3000, this, [this]() {
        if (m_running)
            queryMdns();
    });
    return allOk;
}

void LanDiscovery::stop() {
    if (!m_running && !m_beat && !m_mdns && !m_portal && !m_probe)
        return;

    m_heartbeatTimer.stop();
    m_mdnsTimer.stop();
    m_sweepTimer.stop();
    m_neighborTimer.stop();
    m_probeTimer.stop();
    m_ptrTimer.stop();
    m_flushTimer.stop();
    m_ssdpTimer.stop();
    if (m_serviceProbe)
        m_serviceProbe->cancelAll();
    if (m_ssdpProbe)
        m_ssdpProbe->stop();
    m_profiledAt.clear();

    for (QDnsLookup* lookup : m_ptrInFlight)
        lookup->deleteLater();
    m_ptrInFlight.clear();
    m_ptrQueue.clear();

    closeSockets();
    m_portalActive = false;

    const bool wasRunning = m_running;
    m_running = false;
    if (wasRunning) {
        emit runningChanged();
        emit channelChanged();
    }
}

void LanDiscovery::closeSockets() {
    const auto release = [](QUdpSocket*& socket) {
        if (!socket)
            return;
        socket->disconnect();
        socket->close();
        socket->deleteLater();
        socket = nullptr;
    };
    release(m_beat);
    release(m_mdns);
    release(m_portal);
    release(m_probe);
}

void LanDiscovery::refreshLocalInterfaces() {
    m_localIps.clear();
    m_localNets.clear();
    m_broadcastTargets.clear();
    m_multicastInterfaces.clear();
    m_primaryIp = QHostAddress();
    QStringList summary;

    for (const QNetworkInterface& iface : QNetworkInterface::allInterfaces()) {
        const auto flags = iface.flags();
        if (!(flags & QNetworkInterface::IsUp) || !(flags & QNetworkInterface::IsRunning)
            || (flags & QNetworkInterface::IsLoopBack))
            continue;
        // 隧道网卡（Tailscale / WireGuard / OpenVPN / tun / tap / PPP）整体跳过：
        // 其地址既不进本机地址表，也不参与广播与组播。
        // Skip tunnel NICs entirely: their addresses never enter our local set nor broadcasts.
        if (isTunnelInterfaceName(iface.name()) || isTunnelInterfaceName(iface.humanReadableName()))
            continue;

        bool hasV4 = false;
        for (const QNetworkAddressEntry& entry : iface.addressEntries()) {
            const QHostAddress ip = entry.ip();
            if (!isUnicastIpv4(ip))
                continue;
            hasV4 = true;
            m_localIps.insert(ip.toString());
            if (entry.broadcast().protocol() == QAbstractSocket::IPv4Protocol)
                m_broadcastTargets.append(entry.broadcast());
            if (entry.netmask().protocol() == QAbstractSocket::IPv4Protocol) {
                const quint32 mask = entry.netmask().toIPv4Address();
                if (mask != 0)
                    m_localNets.append({ip.toIPv4Address() & mask, mask});
            }
            if (m_primaryIp.isNull())
                m_primaryIp = ip;
            summary << QStringLiteral("%1@%2").arg(ip.toString(), iface.humanReadableName());
        }
        if (hasV4 && (flags & QNetworkInterface::CanMulticast))
            m_multicastInterfaces.append(iface);
    }

    const QString merged = summary.join(QStringLiteral(", "));
    if (merged == m_localSummary)
        return;
    m_localSummary = merged;
    emit localAddressChanged();
}

bool LanDiscovery::setupHeartbeat() {
    m_beat = new QUdpSocket(this);
    if (!m_beat->bind(QHostAddress::AnyIPv4, m_cfg.heartbeatPort,
                      QUdpSocket::ShareAddress | QUdpSocket::ReuseAddressHint)) {
        emit logMessage(QStringLiteral("心跳端口 UDP%1 绑定失败: %2")
                            .arg(m_cfg.heartbeatPort)
                            .arg(m_beat->errorString()));
        delete m_beat;
        m_beat = nullptr;
        return false;
    }
    enableBroadcastOption(m_beat);
    connect(m_beat, &QUdpSocket::readyRead, this, &LanDiscovery::onHeartbeatReadyRead);
    return true;
}

bool LanDiscovery::setupMdns() {
    m_mdns = new QUdpSocket(this);
    if (!m_mdns->bind(QHostAddress::AnyIPv4, m_cfg.mdnsPort,
                      QUdpSocket::ShareAddress | QUdpSocket::ReuseAddressHint)) {
        emit logMessage(QStringLiteral("mDNS 端口 UDP%1 绑定失败: %2")
                            .arg(m_cfg.mdnsPort)
                            .arg(m_mdns->errorString()));
        delete m_mdns;
        m_mdns = nullptr;
        return false;
    }
    m_mdns->setSocketOption(QAbstractSocket::MulticastTtlOption, 255);
    m_mdns->setSocketOption(QAbstractSocket::MulticastLoopbackOption, 1);
    for (const QNetworkInterface& iface : m_multicastInterfaces) {
        m_mdns->joinMulticastGroup(kMdnsGroup, iface);
        m_joinedInterfaces.insert(iface.name());
    }
    connect(m_mdns, &QUdpSocket::readyRead, this, &LanDiscovery::onMdnsReadyRead);
    return true;
}

bool LanDiscovery::setupPortalChannel() {
    m_portal = new QUdpSocket(this);
    // Portal 前只放行 UDP53，因此必须占用该端口收发 / Only UDP 53 survives the portal ACL.
    if (!m_portal->bind(QHostAddress::AnyIPv4, m_cfg.portalPort,
                        QUdpSocket::ShareAddress | QUdpSocket::ReuseAddressHint)) {
        m_portalError = QStringLiteral("UDP%1 绑定失败（需要管理员权限）: %2")
                            .arg(m_cfg.portalPort)
                            .arg(m_portal->errorString());
        delete m_portal;
        m_portal = nullptr;
        m_portalActive = false;
        emit channelChanged();
        emit logMessage(m_portalError);
        return false;
    }
    enableBroadcastOption(m_portal);
    connect(m_portal, &QUdpSocket::readyRead, this, &LanDiscovery::onPortalReadyRead);
    m_portalActive = true;
    m_portalError.clear();
    emit channelChanged();
    return true;
}

bool LanDiscovery::setupProbeSocket() {
    m_probe = new QUdpSocket(this);
    if (!m_probe->bind(QHostAddress::AnyIPv4, 0, QUdpSocket::ShareAddress)) {
        delete m_probe;
        m_probe = nullptr;
        return false;
    }
    connect(m_probe, &QUdpSocket::readyRead, this, &LanDiscovery::onProbeReadyRead);
    return true;
}

LanDiscovery::PeerIdentity LanDiscovery::localIdentity() const {
    PeerIdentity peer;
    peer.valid = true;
    peer.id = m_cfg.deviceId;
    peer.host = m_cfg.hostName;
    peer.nick = m_cfg.nickname;
    peer.classId = m_cfg.classId;
    peer.model = QSysInfo::productType();
    peer.port = m_cfg.heartbeatPort;
    peer.accountTag = m_cfg.accountTag;

    // ── 把自己知道的一切都报出去（只走本 App 通道，交给对端展示）──
    // ── Declare everything we know; only travels on our own channel. ──
    peer.os = QSysInfo::prettyProductName();
    peer.arch = QSysInfo::currentCpuArchitecture();
    peer.appVersion = QCoreApplication::applicationVersion().isEmpty()
                          ? QStringLiteral("1.0")
                          : QCoreApplication::applicationVersion();
    if (m_startMsec > 0)
        peer.uptimeSec = (QDateTime::currentMSecsSinceEpoch() - m_startMsec) / 1000;

    QStringList caps;
    caps << QStringLiteral("disc");
    if (m_cfg.enableMdns)
        caps << QStringLiteral("mdns");
    if (m_portalActive)
        caps << QStringLiteral("portal53");
    if (m_cfg.enableServiceProbe)
        caps << QStringLiteral("probe");
    peer.capabilities = caps.join(QLatin1Char(','));

    // 网卡清单：最多 4 条，隧道网卡不参与（VPN 彻底隔离）。
    // Interface list: at most 4 entries, tunnel interfaces excluded.
    QStringList ifaces;
    QStringList macs;
    for (const QNetworkInterface& iface : QNetworkInterface::allInterfaces()) {
        if (ifaces.size() >= 4)
            break;
        const auto flags = iface.flags();
        if (!(flags & QNetworkInterface::IsUp) || !(flags & QNetworkInterface::IsRunning)
            || (flags & QNetworkInterface::IsLoopBack))
            continue;
        if (isTunnelInterfaceName(iface.humanReadableName())
            || isTunnelInterfaceName(iface.name()))
            continue;
        QString ip;
        for (const QNetworkAddressEntry& entry : iface.addressEntries()) {
            if (entry.ip().protocol() == QAbstractSocket::IPv4Protocol && !entry.ip().isLoopback()) {
                ip = entry.ip().toString();
                break;
            }
        }
        if (ip.isEmpty())
            continue;
        const QString mac = iface.hardwareAddress();
        if (peer.primaryMac.isEmpty())
            peer.primaryMac = mac;
        if (!mac.isEmpty() && !macs.contains(mac))
            macs << mac;
        const QString lower = iface.humanReadableName().toLower();
        const QString kind = lower.contains(QStringLiteral("wlan"))
                                 || lower.contains(QStringLiteral("wi-fi"))
                                 || lower.contains(QStringLiteral("wifi"))
                             ? QStringLiteral("wifi")
                             : QStringLiteral("ether");
        ifaces << QStringLiteral("%1|%2|%3|%4")
                      .arg(cleanField(iface.humanReadableName()), ip, mac, kind);
    }
    peer.macs = macs;
    peer.ifaces = ifaces.join(QLatin1Char(','));
    return peer;
}

QByteArray LanDiscovery::identityBlob(bool withMac) const {
    const PeerIdentity peer = localIdentity();
    QStringList parts{
        QStringLiteral("d=gdei.disc"),
        QStringLiteral("v=2"),
        QStringLiteral("id=%1").arg(cleanField(peer.id)),
        QStringLiteral("h=%1").arg(cleanField(peer.host)),
        QStringLiteral("n=%1").arg(cleanField(peer.nick)),
        QStringLiteral("c=%1").arg(cleanField(peer.classId)),
        QStringLiteral("m=%1").arg(cleanField(peer.model)),
        QStringLiteral("p=%1").arg(peer.port),
        QStringLiteral("o=%1").arg(cleanField(peer.os, 64)),
        QStringLiteral("ar=%1").arg(cleanField(peer.arch, 32)),
        QStringLiteral("av=%1").arg(cleanField(peer.appVersion, 24)),
        QStringLiteral("up=%1").arg(peer.uptimeSec),
        QStringLiteral("cap=%1").arg(cleanField(peer.capabilities, 64)),
    };
    // 账号指纹走心跳也走应答：它不可逆、不泄露学号，只用于「同一账号」分组。
    // The account tag rides both the beacon and the answers: irreversible, used only
    // for same-account grouping.
    if (!peer.accountTag.isEmpty())
        parts << QStringLiteral("u=%1").arg(cleanField(peer.accountTag, 32));
    // MAC 只出现在「应答查询」里，不进入 30 秒广播，降低被动嗅探面。
    // MACs only appear in query answers, never in the 30s beacon, to shrink passive exposure.
    if (withMac) {
        parts << QStringLiteral("mac=%1").arg(cleanField(peer.primaryMac, 24));
        parts << QStringLiteral("ifc=%1").arg(cleanField(peer.ifaces, 360));
    }
    return parts.join(QLatin1Char(';')).toUtf8();
}

QStringList LanDiscovery::identityTxtChunks(bool withMac) const {
    // TXT 单条上限 255 字节，按 200 字符切片 / Split into <=255-byte strings.
    const QString blob = QString::fromUtf8(identityBlob(withMac));
    QStringList chunks;
    for (int i = 0; i < blob.size(); i += 200)
        chunks << blob.mid(i, 200);
    return chunks;
}

LanDiscovery::PeerIdentity LanDiscovery::parseIdentity(const QByteArray& blob) {
    PeerIdentity peer;
    const QString text = QString::fromUtf8(blob).trimmed();
    if (text.isEmpty() || !text.contains(QStringLiteral("id=")))
        return peer;

    for (const QString& part : text.split(QLatin1Char(';'))) {
        const int eq = part.indexOf(QLatin1Char('='));
        if (eq <= 0)
            continue;
        const QString key = part.left(eq).trimmed();
        const QString value = part.mid(eq + 1).trimmed();
        if (key == QLatin1String("d")) {
            if (value != QLatin1String("gdei.disc"))
                return peer;
        } else if (key == QLatin1String("id")) {
            peer.id = value;
        } else if (key == QLatin1String("h")) {
            peer.host = value;
        } else if (key == QLatin1String("n")) {
            peer.nick = value;
        } else if (key == QLatin1String("c")) {
            peer.classId = value;
        } else if (key == QLatin1String("m")) {
            peer.model = value;
        } else if (key == QLatin1String("p")) {
            peer.port = value.toUShort();
        } else if (key == QLatin1String("o")) {
            peer.os = value;
        } else if (key == QLatin1String("ar")) {
            peer.arch = value;
        } else if (key == QLatin1String("av")) {
            peer.appVersion = value;
        } else if (key == QLatin1String("mac")) {
            peer.primaryMac = value;
        } else if (key == QLatin1String("ifc")) {
            peer.ifaces = value;
        } else if (key == QLatin1String("up")) {
            bool ok = false;
            const qint64 seconds = value.toLongLong(&ok);
            if (ok)
                peer.uptimeSec = seconds;
        } else if (key == QLatin1String("cap")) {
            peer.capabilities = value;
        } else if (key == QLatin1String("u")) {
            peer.accountTag = value;
        }
    }
    for (const QString& entry : peer.ifaces.split(QLatin1Char(','), Qt::SkipEmptyParts)) {
        const QStringList fields = entry.split(QLatin1Char('|'));
        if (fields.size() >= 3) {
            const QString mac = fields.at(2).trimmed();
            if (!mac.isEmpty() && !peer.macs.contains(mac))
                peer.macs << mac;
        }
    }
    if (peer.macs.isEmpty() && !peer.primaryMac.isEmpty())
        peer.macs << peer.primaryMac;
    peer.valid = !peer.id.isEmpty();
    return peer;
}

LanDiscovery::PeerIdentity LanDiscovery::parseIdentityTxt(const QStringList& chunks) {
    return parseIdentity(chunks.join(QString()).toUtf8());
}

QString LanDiscovery::mdnsInstanceName() const {
    const PeerIdentity peer = localIdentity();
    QString base = peer.nick.trimmed().isEmpty() ? peer.host : peer.nick;
    if (base.trimmed().isEmpty())
        base = QStringLiteral("gdei-device");
    base.replace(QLatin1Char('.'), QLatin1Char('-'));
    return cleanField(base);
}

QString LanDiscovery::mdnsHostServiceName() const {
    // 独立于真实主机名，避免与本机自身的 mDNS 记录打架。
    return QStringLiteral("gdei-%1.local").arg(m_cfg.deviceId.left(8));
}

void LanDiscovery::sendHeartbeat() {
    if (!m_beat)
        return;
    refreshLocalInterfaces(); // 网卡/IP 可能变了 / Interfaces may have changed.
    // 心跳广播不带 MAC / 网卡清单，MAC 只在被查询时单播回答。
    // The beacon carries no MACs; they only travel in unicast answers.
    const QByteArray payload = identityBlob(false);
    m_beat->writeDatagram(payload, kLimitedBroadcast, m_cfg.heartbeatPort);
    for (const QHostAddress& target : m_broadcastTargets)
        m_beat->writeDatagram(payload, target, m_cfg.heartbeatPort);

    // Portal 通道同步探一次，保证刚认证/刚上线时两侧都能看到对方。
    sendPortalProbe();
}

void LanDiscovery::onHeartbeatReadyRead() {
    if (!m_beat)
        return;
    while (m_beat->hasPendingDatagrams()) {
        const QNetworkDatagram datagram = m_beat->receiveDatagram();
        const QHostAddress from = datagram.senderAddress();
        if (ignoreSender(from))
            continue;
        handleIdentityPayload(from, datagram.data(), QStringLiteral("heartbeat"),
                              DiscoveryPriority::Heartbeat);
    }
}

void LanDiscovery::handleIdentityPayload(const QHostAddress& from, const QByteArray& payload,
                                         const QString& sourceKey, int priority) {
    const PeerIdentity peer = parseIdentity(payload);
    if (!peer.valid)
        return;
    if (peer.id == m_cfg.deviceId) // 自己发出去的广播 / Our own broadcast.
        return;
    applyIdentity(from, peer, sourceKey, priority);
}

bool LanDiscovery::inLocalSubnet(const QHostAddress& addr) const {
    if (addr.protocol() != QAbstractSocket::IPv4Protocol)
        return false;
    const quint32 ip = addr.toIPv4Address();
    for (const auto& net : m_localNets) {
        if ((ip & net.second) == net.first)
            return true;
    }
    return false;
}

bool LanDiscovery::ignoreSender(const QHostAddress& from) const {
    if (from.isNull())
        return true;
    if (from.protocol() != QAbstractSocket::IPv4Protocol)
        return true;
    if (m_cfg.debugAcceptLoopback)
        return false;
    // 只接受本机非隧道网段内的来源，其它（含 VPN 网段）一律忽略。
    // Only accept senders on our own non-tunnel subnets; VPN segments are dropped.
    return !isUnicastIpv4(from) || m_localIps.contains(from.toString()) || !inLocalSubnet(from);
}

LanDevice* LanDiscovery::deviceFor(const QHostAddress& addr) {
    const QString key = addr.toString();
    auto it = m_devices.find(key);
    if (it != m_devices.end()) {
        it->lastSeen = QDateTime::currentDateTime();
        if (!it->online) {
            it->online = true;
            markDirty(key);
        }
        return &it.value();
    }

    LanDevice device;
    device.ip = key;
    device.address = addr;
    device.mac = m_macByIp.value(key);
    device.firstSeen = device.lastSeen = QDateTime::currentDateTime();
    device.online = true;
    it = m_devices.insert(key, device);
    markDirty(key, true);
    scheduleReverseLookup(key);
    return &it.value();
}

void LanDiscovery::applyIdentity(const QHostAddress& from, const PeerIdentity& peer,
                                 const QString& sourceKey, int priority) {
    LanDevice* device = deviceFor(from);
    if (!device)
        return;

    device->deviceId = peer.id;
    // 身份由本客户端通道自报，标记为可信节点 / Identity self-reported: trusted node.
    device->trusted = true;
    if (!peer.classId.isEmpty())
        device->classId = peer.classId;
    if (!peer.model.isEmpty() && device->model.isEmpty())
        device->model = peer.model;
    if (peer.port)
        device->servicePort = peer.port;

    if (!peer.host.isEmpty())
        device->hostname = peer.host;
    // ── 对端自报的「全量信息」落库 / Fold in the peer's full self-report ──
    if (!peer.os.isEmpty())
        device->peerOs = peer.os;
    if (!peer.arch.isEmpty())
        device->peerArch = peer.arch;
    if (!peer.appVersion.isEmpty())
        device->appVersion = peer.appVersion;
    if (!peer.capabilities.isEmpty())
        device->capabilities = peer.capabilities;
    if (peer.uptimeSec >= 0)
        device->peerUptimeSec = peer.uptimeSec;
    // 账号归属：只有双方都有指纹且相同才算「同一账号的设备」。
    // Same-account grouping: only when both sides carry the same tag.
    {
        const bool owned = !peer.accountTag.isEmpty() && !m_cfg.accountTag.isEmpty()
                           && peer.accountTag == m_cfg.accountTag;
        if (device->accountTag != peer.accountTag || device->accountOwned != owned) {
            device->accountTag = peer.accountTag;
            device->accountOwned = owned;
            markDirty(device->ip);
        }
    }
    if (!peer.ifaces.isEmpty()) {
        // name|ip|mac|kind -> "name ip mac kind"，多网卡用 · 连接，便于直接展示。
        // Turn the pipe-encoded list into something readable straight away.
        QStringList readable;
        for (const QString& entry : peer.ifaces.split(QLatin1Char(','), Qt::SkipEmptyParts)) {
            QStringList fields = entry.split(QLatin1Char('|'));
            while (fields.size() < 4)
                fields << QString();
            readable << QStringLiteral("%1 %2 %3 (%4)")
                            .arg(fields.at(0).trimmed(), fields.at(1).trimmed(),
                                 fields.at(2).trimmed(), fields.at(3).trimmed());
        }
        device->peerIfaces = readable.join(QStringLiteral(" · "));
    }
    if (!peer.macs.isEmpty())
        device->peerMacs = peer.macs;
    // ARP 只看到「对端出网的那张网卡」，对端自报可以补全其它网卡。
    // ARP only reveals the egress NIC; the peer report completes the rest.
    if (device->mac.isEmpty() && !peer.primaryMac.isEmpty())
        device->mac = peer.primaryMac;
    if (!device->services.contains(QStringLiteral("_gdei._udp")))
        device->services << QStringLiteral("_gdei._udp");

    if (!peer.nick.isEmpty()) {
        device->nickname = peer.nick;
        offerName(*device, priority, peer.nick, sourceKey);
    } else if (!peer.host.isEmpty()) {
        offerName(*device, priority, peer.host, sourceKey);
    } else if (!sourceKey.isEmpty() && !device->sources.contains(sourceKey)) {
        device->sources << sourceKey;
        markDirty(from.toString());
    }
}

void LanDiscovery::offerName(LanDevice& device, int priority, const QString& name,
                             const QString& sourceKey) {
    const QString cleaned = name.trimmed();
    if (!cleaned.isEmpty() && priority >= device.namePriority) {
        device.namePriority = priority;
        device.displayName = cleaned;
    }
    if (!sourceKey.isEmpty() && !device.sources.contains(sourceKey))
        device.sources << sourceKey;
    if (device.displayName.isEmpty())
        device.displayName = QStringLiteral("未知");
    markDirty(device.ip);
}

void LanDiscovery::markDirty(const QString& ip, bool isNew) {
    m_dirty.insert(ip);
    if (isNew)
        m_newcomers.insert(ip);
    if (!m_flushTimer.isActive())
        m_flushTimer.start();
}

void LanDiscovery::flushChanges() {
    const QSet<QString> dirty = m_dirty;
    const QSet<QString> newcomers = m_newcomers;
    m_dirty.clear();
    m_newcomers.clear();

    bool countChanged = false;
    for (const QString& ip : dirty) {
        auto it = m_devices.find(ip);
        if (it == m_devices.end())
            continue;
        const LanDevice snapshot = it.value();
        if (newcomers.contains(ip)) {
            emit deviceAdded(snapshot);
            countChanged = true;
        } else {
            emit deviceChanged(snapshot);
        }
    }
    if (countChanged)
        emit deviceCountChanged();
}

void LanDiscovery::sweepDevices() {
    const QDateTime now = QDateTime::currentDateTime();
    QStringList toRemove;

    for (auto it = m_devices.begin(); it != m_devices.end(); ++it) {
        LanDevice& device = it.value();
        // 只有邻居表一条来源的设备：ARP 表里有它说明物理在线，不做超时剔除。
        // ARP-only devices stay online: presence in the neighbour table means it is there.
        const bool arpOnly = device.sources.size() == 1 && device.sources.first() == QLatin1String("arp");
        if (arpOnly) {
            if (!device.online) {
                device.online = true;
                markDirty(it.key());
            }
            continue;
        }

        const qint64 age = device.lastSeen.msecsTo(now);
        if (device.online && age > m_cfg.deviceTimeoutMs) {
            device.online = false;
            markDirty(it.key());
        }
        if (!device.online
            && age > qint64(m_cfg.deviceTimeoutMs) * qMax(1, m_cfg.removeAfterTimeouts)) {
            toRemove << it.key();
        }
    }

    for (const QString& ip : toRemove) {
        m_devices.remove(ip);
        emit deviceRemoved(ip);
    }
    if (!toRemove.isEmpty())
        emit deviceCountChanged();
}

void LanDiscovery::pollNeighbors() {
    if (!m_cfg.enableArpTable)
        return;
    if (m_devices.size() > 500) // 名单上限保护 / Bound the list.
        return;

    const QList<NeighborEntry> entries = NeighborCache::snapshot();
    for (const NeighborEntry& entry : entries) {
        const QString ip = entry.address.toString();
        if (!isUnicastIpv4(entry.address) || m_localIps.contains(ip))
            continue;
        // 邻居表里跨网段 / VPN 网段的条目一律丢弃 / Drop off-subnet and VPN neighbours.
        if (!inLocalSubnet(entry.address))
            continue;
        m_macByIp.insert(ip, entry.mac);

        auto it = m_devices.find(ip);
        if (it != m_devices.end()) {
            if (it->mac != entry.mac) {
                it->mac = entry.mac;
                markDirty(ip);
            }
            if (!it->sources.contains(QStringLiteral("arp")))
                it->sources << QStringLiteral("arp");
            continue;
        }
        // 邻居表里出现但从未收到任何广播：先占位，名字留「未知」，且必然是可信度未知的节点。
        LanDevice* device = deviceFor(entry.address);
        if (!device)
            continue;
        device->mac = entry.mac;
        if (!device->sources.contains(QStringLiteral("arp")))
            device->sources << QStringLiteral("arp");
        markDirty(ip);
    }

    // 每轮顺手补齐：厂商、网关标记、端口探测排队。
    // Each round also refreshes vendor, gateway flag and the probe queue.
    bool touched = false;
    for (auto it = m_devices.begin(); it != m_devices.end(); ++it) {
        LanDevice& device = it.value();
        if (!device.mac.isEmpty() && device.vendor.isEmpty()) {
            const QString vendor = OuiDatabase::vendorForMac(device.mac);
            if (!vendor.isEmpty()) {
                device.vendor = vendor;
                markDirty(it.key());
                touched = true;
            }
        }
        const bool gateway = !m_gatewayIp.isEmpty() && device.ip == m_gatewayIp;
        if (device.isGateway != gateway) {
            device.isGateway = gateway;
            markDirty(it.key());
            touched = true;
        }
        if (device.isGateway && !device.sources.contains(QStringLiteral("gateway")))
            device.sources << QStringLiteral("gateway");
    }
    Q_UNUSED(touched);

    queueProfiles();
}

void LanDiscovery::queryMdns() {
    if (!m_mdns)
        return;

    // 常见服务类型 + 我方服务：拿到 PTR/SRV/TXT/A 即可拼出主机名。
    static const QStringList kServices{
        QStringLiteral("_services._dns-sd._udp.local"),
        QStringLiteral("_gdei._udp.local"),
        QStringLiteral("_device-info._tcp.local"),
        QStringLiteral("_workstation._tcp.local"),
        QStringLiteral("_smb._tcp.local"),
        QStringLiteral("_http._tcp.local"),
        QStringLiteral("_https._tcp.local"),
        QStringLiteral("_ipp._tcp.local"),
        QStringLiteral("_ipps._tcp.local"),
        QStringLiteral("_printer._tcp.local"),
        QStringLiteral("_ssh._tcp.local"),
        QStringLiteral("_sftp-ssh._tcp.local"),
        QStringLiteral("_afpovertcp._tcp.local"),
        QStringLiteral("_airplay._tcp.local"),
        QStringLiteral("_raop._tcp.local"),
        QStringLiteral("_companion-link._tcp.local"),
        QStringLiteral("_googlecast._tcp.local"),
        QStringLiteral("_rfb._tcp.local"),
        QStringLiteral("_nfs._tcp.local"),
        QStringLiteral("_qdiscover._tcp.local"),
    };

    for (const QNetworkInterface& iface : m_multicastInterfaces) {
        if (!m_joinedInterfaces.contains(iface.name())) {
            m_mdns->joinMulticastGroup(kMdnsGroup, iface);
            m_joinedInterfaces.insert(iface.name());
        }
        m_mdns->setMulticastInterface(iface);
    }

    for (const QString& service : kServices) {
        const dns::Message query =
            dns::Message::makeQuery(service, dns::TypePTR, false, dns::Message::randomId());
        const QByteArray wire = query.toWire();
        if (wire.isEmpty())
            continue;
        m_mdns->writeDatagram(wire, kMdnsGroup, m_cfg.mdnsPort);
    }
}

void LanDiscovery::onMdnsReadyRead() {
    if (!m_mdns)
        return;
    while (m_mdns->hasPendingDatagrams()) {
        const QNetworkDatagram datagram = m_mdns->receiveDatagram();
        if (ignoreSender(datagram.senderAddress()))
            continue;
        handleMdnsDatagram(datagram);
    }
}

void LanDiscovery::handleMdnsDatagram(const QNetworkDatagram& datagram) {
    const QHostAddress from = datagram.senderAddress();
    if (ignoreSender(from))
        return;

    dns::Message message;
    if (!dns::Message::fromWire(datagram.data(), message))
        return;

    if (!message.isResponse()) { // 有人查询，看看要不要应答 / Someone asked: maybe answer.
        answerMdnsQuery(datagram, message);
        return;
    }

    const QList<dns::Record> records = message.answers + message.additionals;

    // 第一遍：建 instance -> host 映射并聚合服务 / Pass 1: instance->host and services.
    for (const dns::Record& record : records) {
        if (record.type != dns::TypeSRV)
            continue;
        const QString instance = dns::Message::normalized(record.name);
        const QString host = dns::Message::stripLocal(record.srvTarget);
        if (host.isEmpty())
            continue;
        m_instanceHost.insert(instance, host);

        HostAggregate& aggregate = m_hostAgg[host];
        const QString service = dns::Message::serviceOf(record.name);
        if (!service.isEmpty() && !aggregate.services.contains(service))
            aggregate.services << service;
        if (record.srvPort)
            aggregate.port = record.srvPort;
    }

    // 第二遍：TXT（含我方服务身份与设备型号）/ Pass 2: TXT records.
    for (const dns::Record& record : records) {
        if (record.type != dns::TypeTXT)
            continue;
        const QString service = dns::Message::serviceOf(record.name);

        if (service == QLatin1String("_gdei._udp")) {
            const PeerIdentity peer = parseIdentityTxt(record.text);
            if (peer.valid && peer.id != m_cfg.deviceId)
                applyIdentity(from, peer, QStringLiteral("mdns"), DiscoveryPriority::Heartbeat);
            continue;
        }

        if (service == QLatin1String("_device-info")) {
            const QString host = m_instanceHost.value(dns::Message::normalized(record.name));
            if (host.isEmpty())
                continue;
            for (const QString& entry : record.text) {
                if (entry.startsWith(QLatin1String("model=")) && m_hostAgg[host].model.isEmpty())
                    m_hostAgg[host].model = entry.mid(6);
            }
        }
    }

    // 第三遍：A 记录（只采信发送者自己声明的地址）/ Pass 3: A records from the sender itself.
    for (const dns::Record& record : records) {
        if (record.type != dns::TypeA)
            continue;
        if (!isUnicastIpv4(record.address))
            continue;
        if (record.address != from) // 组播响应里夹带的第三方记录不可信 / Ignore third-party records.
            continue;

        const QString host = dns::Message::stripLocal(record.name);
        if (host.isEmpty() || host.startsWith(QLatin1Char('_')))
            continue;

        LanDevice* device = deviceFor(record.address);
        if (!device)
            continue;
        if (device->hostname.isEmpty())
            device->hostname = host;
        offerName(*device, DiscoveryPriority::Mdns, host, QStringLiteral("mdns"));

        const HostAggregate aggregate = m_hostAgg.value(host);
        for (const QString& service : aggregate.services) {
            if (!device->services.contains(service))
                device->services << service;
        }
        if (!aggregate.model.isEmpty() && device->model.isEmpty())
            device->model = aggregate.model;
        if (aggregate.port && !device->servicePort)
            device->servicePort = aggregate.port;
        markDirty(device->ip);
    }
}

void LanDiscovery::answerMdnsQuery(const QNetworkDatagram& datagram, const dns::Message& message) {
    const QHostAddress from = datagram.senderAddress();
    if (ignoreSender(from))
        return;

    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (now - m_lastMdnsAnswerMs < 1000) // 应答限流，避免被刷成广播风暴 / Rate limit answers.
        return;

    bool asked = false;
    bool unicastOnly = true;
    for (const dns::Question& question : message.questions) {
        const QString name = dns::Message::normalized(question.name);
        if (name == kGdeiService && (question.type == dns::TypePTR || question.type == dns::TypeANY))
            asked = true;
        if (name == dns::Message::normalized(mdnsHostServiceName())
            && (question.type == dns::TypeA || question.type == dns::TypeANY))
            asked = true;
        if (question.qclass != dns::ClassINUnicast)
            unicastOnly = false;
    }
    if (!asked)
        return;

    dns::Message response;
    response.id = 0;
    response.flags = dns::FlagResponse | dns::FlagAuthoritative;

    const QString instance = mdnsInstanceName() + QStringLiteral("._gdei._udp.local");
    const QString hostName = mdnsHostServiceName();
    const QHostAddress selfIp = m_primaryIp.isNull() ? from : m_primaryIp;

    response.answers << dns::Message::makePtrRecord(kGdeiService, instance, 120);
    response.answers << dns::Message::makeSrvRecord(instance, hostName, m_cfg.heartbeatPort, 120);
    response.answers << dns::Message::makeTxtRecord(instance, identityTxtChunks(true), 120);
    response.additionals << dns::Message::makeARecord(hostName, selfIp, 120);

    const QByteArray wire = response.toWire();
    if (wire.isEmpty())
        return;

    if (unicastOnly)
        m_mdns->writeDatagram(wire, from, datagram.senderPort());
    else
        m_mdns->writeDatagram(wire, kMdnsGroup, m_cfg.mdnsPort);
    m_lastMdnsAnswerMs = now;
}

void LanDiscovery::sendPortalProbe() {
    if (!m_portal || !m_portalActive)
        return;

    // 用正常的 DNS 查询外形，穿过只放行 53 的 ACL / Plain DNS-shaped TXT query.
    const QString qname = QStringLiteral("p.%1.%2.gdei.local")
                              .arg(m_cfg.deviceId.left(6))
                              .arg(++m_seq);
    const dns::Message query =
        dns::Message::makeQuery(qname, dns::TypeTXT, true, dns::Message::randomId());
    const QByteArray wire = query.toWire();
    if (wire.isEmpty())
        return;

    m_portal->writeDatagram(wire, kLimitedBroadcast, m_cfg.portalPort);
    for (const QHostAddress& target : m_broadcastTargets)
        m_portal->writeDatagram(wire, target, m_cfg.portalPort);
}

void LanDiscovery::onPortalReadyRead() {
    if (!m_portal)
        return;
    while (m_portal->hasPendingDatagrams()) {
        const QNetworkDatagram datagram = m_portal->receiveDatagram();
        if (ignoreSender(datagram.senderAddress()))
            continue;
        handlePortalDatagram(datagram);
    }
}

void LanDiscovery::handlePortalDatagram(const QNetworkDatagram& datagram) {
    const QHostAddress from = datagram.senderAddress();
    if (ignoreSender(from))
        return;

    dns::Message message;
    if (!dns::Message::fromWire(datagram.data(), message))
        return;

    if (message.isResponse()) {
        if (message.answers.isEmpty())
            return;
        const dns::Record& answer = message.answers.first();
        if (answer.type != dns::TypeTXT)
            return;
        const PeerIdentity peer = parseIdentityTxt(answer.text);
        if (!peer.valid || peer.id == m_cfg.deviceId)
            return;
        applyIdentity(from, peer, QStringLiteral("portal53"), DiscoveryPriority::Heartbeat);
        return;
    }

    // 对端探测 → 用自己身份单播应答 / Peer probe: answer with our identity.
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (now - m_lastPortalAnswerMs < 500)
        return;

    for (const dns::Question& question : message.questions) {
        const QString name = dns::Message::normalized(question.name);
        if (!name.startsWith(QLatin1String("p.")) || !name.endsWith(kPortalProbeSuffix))
            continue;
        if (question.type != dns::TypeTXT && question.type != dns::TypeANY)
            continue;

        dns::Message response;
        response.id = message.id;
        response.flags = dns::FlagResponse | dns::FlagAuthoritative;
        response.answers << dns::Message::makeTxtRecord(question.name, identityTxtChunks(true), 0);

        const QByteArray wire = response.toWire();
        if (wire.isEmpty())
            continue;
        m_portal->writeDatagram(wire, from, datagram.senderPort());
        m_lastPortalAnswerMs = now;
    }
}

void LanDiscovery::probeUnknownNames() {
    if (!m_cfg.enableNbns || !m_probe)
        return;

    if (m_pendingNbns.size() > 200)
        m_pendingNbns.clear();

    for (auto it = m_devices.begin(); it != m_devices.end(); ++it) {
        LanDevice& device = it.value();
        // 已有名字且已拿到工作组/厂商的机器不再重复查询，控制流量。
        // Skip hosts that already have a name plus workgroup or vendor info.
        if (device.hasName() && (!device.workgroup.isEmpty() || !device.vendor.isEmpty()))
            continue;
        if (m_nbnsTries.value(it.key()) >= 2)
            continue;

        const quint16 txid = dns::Message::randomId();
        m_pendingNbns.insert(txid, it.key());
        m_nbnsTries[it.key()] += 1;
        m_probe->writeDatagram(NetbiosName::buildNbstatQuery(txid), QHostAddress(it.key()), 137);
    }
}

void LanDiscovery::onProbeReadyRead() {
    if (!m_probe)
        return;
    while (m_probe->hasPendingDatagrams()) {
        const QNetworkDatagram datagram = m_probe->receiveDatagram();
        const quint16 txid = NetbiosName::transactionIdOf(datagram.data());
        const QString ip = m_pendingNbns.take(txid);
        const NbstatInfo nb = NetbiosName::parseNbstatFull(datagram.data(), txid);
        if (!nb.valid)
            continue;
        const QString name = nb.workstation;

        QString key = ip;
        if (key.isEmpty() || !m_devices.contains(key))
            key = datagram.senderAddress().toString();
        auto it = m_devices.find(key);
        if (it == m_devices.end())
            continue;
        if (it->hostname.isEmpty())
            it->hostname = name;
        // 工作组、名称表与 MAC 一并落库：NetBIOS 会直接给出网卡 MAC。
        // Also keep workgroup, the full name table and the adapter MAC.
        bool changed = false;
        if (!nb.workgroup.isEmpty() && it->workgroup != nb.workgroup) {
            it->workgroup = nb.workgroup;
            changed = true;
        }
        if (!nb.names.isEmpty() && it->nbNames != nb.names) {
            it->nbNames = nb.names;
            changed = true;
        }
        if (it->mac.isEmpty() && !nb.mac.isEmpty()) {
            it->mac = nb.mac.toLower();
            const QString vendor = OuiDatabase::vendorForMac(it->mac);
            if (!vendor.isEmpty())
                it->vendor = vendor;
            changed = true;
        }
        if (!it->sources.contains(QStringLiteral("nbns")))
            it->sources << QStringLiteral("nbns");
        offerName(it.value(), DiscoveryPriority::Nbns, name, QStringLiteral("nbns"));
        if (changed)
            markDirty(key);
        inferOs(it.value());
    }
}

void LanDiscovery::scheduleReverseLookup(const QString& ip) {
    if (!m_cfg.enableReverseDns)
        return;
    if (m_ptrTried.contains(ip) || m_ptrQueue.contains(ip))
        return;
    m_ptrQueue << ip;
    if (!m_ptrTimer.isActive())
        m_ptrTimer.start();
}

void LanDiscovery::pumpReverseDns() {
    while (m_ptrInFlight.size() < 6 && !m_ptrQueue.isEmpty()) {
        const QString ip = m_ptrQueue.takeFirst();
        const QString arpa = reverseArpaName(ip);
        if (arpa.isEmpty())
            continue;
        m_ptrTried.insert(ip);

        QDnsLookup* lookup = new QDnsLookup(this);
        connect(lookup, &QDnsLookup::finished, this, [this, lookup, ip]() {
            m_ptrInFlight.remove(ip);
            if (lookup->error() == QDnsLookup::NoError && !lookup->pointerRecords().isEmpty()) {
                QString name = lookup->pointerRecords().first().value();
                while (name.endsWith(QLatin1Char('.')))
                    name.chop(1);
                if (!name.isEmpty()) {
                    auto it = m_devices.find(ip);
                    if (it != m_devices.end())
                        offerName(it.value(), DiscoveryPriority::ReverseDns, name,
                                  QStringLiteral("ptr"));
                }
            }
            lookup->deleteLater();
            pumpReverseDns();
        });
        m_ptrInFlight.insert(ip, lookup);
        lookup->setType(QDnsLookup::PTR);
        lookup->setName(arpa);
        lookup->lookup();
    }

    if (m_ptrQueue.isEmpty() && m_ptrInFlight.isEmpty())
        m_ptrTimer.stop();
}

// ───────────────────────── 档案增强 / Profile enrichment ─────────────────────────

void LanDiscovery::refreshGateway() {
    const QString gateway = NeighborCache::defaultGatewayV4();
    if (gateway == m_gatewayIp)
        return;
    m_gatewayIp = gateway;
}

void LanDiscovery::queueProfiles() {
    if (!m_cfg.enableServiceProbe || !m_serviceProbe || !m_running)
        return;
    if (m_serviceProbe->isBusy())
        return; // 一次只跑一台，避免影响内网 / One host at a time.

    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    const qint64 cooldown = qMax(30000, m_cfg.serviceProbeIntervalMs);

    for (auto it = m_devices.begin(); it != m_devices.end(); ++it) {
        const QString ip = it.key();
        if (it->self)
            continue;
        // 可信门禁：主动 TCP 端口探测只面向同 App 可信节点；非可信主机仅靠
        // ARP / NetBIOS / SSDP 被动应答补识别，不逐端口主动连接。
        // Trust gate: active TCP probing targets GDEI peers only; untrusted hosts
        // are identified passively via ARP/NBNS/SSDP, never by active port connect.
        if (!it->trusted)
            continue;
        const qint64 last = m_profiledAt.value(ip, 0);
        if (last != 0 && now - last < cooldown)
            continue;
        m_profiledAt.insert(ip, now);
        m_serviceProbe->probe(ip);
        return; // 交给 finished 回调后再继续 / Continue from the finished callback.
    }
}

void LanDiscovery::onServiceFinished(const QString& ip, const QList<gdei::ServiceHit>& hits) {
    auto it = m_devices.find(ip);
    if (it == m_devices.end()) {
        queueProfiles();
        return;
    }

    LanDevice& device = it.value();
    device.profiled = true;
    device.openServices.clear();
    for (const ServiceHit& hit : hits) {
        const QString entry = QStringLiteral("%1:%2").arg(hit.service).arg(hit.port);
        if (!device.openServices.contains(entry))
            device.openServices << entry;
        if (!hit.banner.isEmpty() && ServiceProbe::isWebPort(hit.port)) {
            if (device.httpServer.isEmpty())
                device.httpServer = hit.banner;
        } else if (!hit.banner.isEmpty() && ServiceProbe::isTlsPort(hit.port)) {
            // TLS 证书 CN 常常就是设备主机名 / Cert CN often carries the host name.
            if (device.tlsCn.isEmpty())
                device.tlsCn = hit.banner;
        }
        if (!hit.title.isEmpty() && device.httpTitle.isEmpty())
            device.httpTitle = hit.title;
        if (hit.port == 22 && !hit.banner.isEmpty() && device.sshBanner.isEmpty())
            device.sshBanner = hit.banner;
    }
    // 证书 CN 只作为信息展示，不参与命名：路由器的自签证书常写 localhost 或裸 IP，
    // 拿它当设备名反而比「未知」更误导。
    // Certificate CN is informational only: self-signed router certs often say "localhost"
    // or a bare IP, which would be worse than showing "unknown".
    device.sources.removeAll(QStringLiteral("ports"));
    if (!device.openServices.isEmpty())
        device.sources << QStringLiteral("ports");

    inferOs(device);
    markDirty(ip);
    queueProfiles();
}

void LanDiscovery::onSsdpFound(const QString& ip, const QString& server, const QString& location,
                               const QString& deviceType, const QString& usn) {
    Q_UNUSED(deviceType);
    Q_UNUSED(usn);
    if (!m_running || !isUnicastIpv4(QHostAddress(ip)) || !inLocalSubnet(QHostAddress(ip)))
        return;

    LanDevice* device = deviceFor(QHostAddress(ip));
    if (!device)
        return;

    bool changed = false;
    if (!server.isEmpty() && device->ssdpServer != server) {
        device->ssdpServer = server;
        changed = true;
    }
    if (!location.isEmpty() && device->ssdpLocation != location) {
        device->ssdpLocation = location;
        changed = true;
    }
    if (!device->sources.contains(QStringLiteral("ssdp")))
        device->sources << QStringLiteral("ssdp");
    inferOs(*device);
    if (changed)
        markDirty(ip);
}

void LanDiscovery::onSsdpDescribed(const QString& ip, const QString& friendlyName,
                                   const QString& modelName, const QString& manufacturer,
                                   const QString& modelNumber) {
    if (!m_running)
        return;
    auto it = m_devices.find(ip);
    if (it == m_devices.end())
        return;

    LanDevice& device = it.value();
    bool changed = false;
    if (!modelName.isEmpty() || !modelNumber.isEmpty()) {
        const QString model = modelName.isEmpty() ? modelNumber
                              : modelNumber.isEmpty() ? modelName
                              : QStringLiteral("%1 %2").arg(modelName, modelNumber);
        if (device.ssdpModel != model) {
            device.ssdpModel = model;
            changed = true;
        }
        if (device.model.isEmpty())
            device.model = model;
    }
    if (!manufacturer.isEmpty() && device.ssdpManufacturer != manufacturer) {
        device.ssdpManufacturer = manufacturer;
        changed = true;
    }
    // 注意：UPnP 的 manufacturer 常常是「MiniUPnP」这类软件名，不能当成硬件厂商，
    // 只保留在 ssdpManufacturer 字段里，vendor 始终以 MAC OUI 为准。
    // Note: UPnP manufacturer is often software ("MiniUPnP"), so it never fills vendor;
    // vendor stays MAC-OUI based.
    if (!friendlyName.isEmpty() && !isGenericUpnpName(friendlyName)) {
        offerName(device, DiscoveryPriority::Ssdp, friendlyName, QStringLiteral("ssdp"));
        changed = true;
    }
    inferOs(device);
    if (changed)
        markDirty(ip);
}

void LanDiscovery::inferOs(LanDevice& device) const {
    const QString ssdp = device.ssdpServer.toLower();
    const QString http = device.httpServer.toLower();
    const QStringList& ports = device.openServices;

    // SSH 横幅是最硬的 Linux 证据（OpenSSH/Cisco/Dropbear 各不相同）。
    // The SSH banner is the hardest Unix-ish evidence.
    const QString ssh = device.sshBanner.toLower();
    if (!ssh.isEmpty()) {
        if (ssh.contains(QStringLiteral("ubuntu")) || ssh.contains(QStringLiteral("debian"))
            || ssh.contains(QStringLiteral("raspberry")) || ssh.contains(QStringLiteral("openwrt"))) {
            device.osGuess = ssdp.contains(QStringLiteral("openwrt")) ? QStringLiteral("OpenWrt")
                                                                     : QStringLiteral("Linux");
            return;
        }
        if (ssh.contains(QStringLiteral("dropbear"))) {
            device.osGuess = QStringLiteral("嵌入式 Linux");
            return;
        }
        if (ssh.contains(QStringLiteral("cisco")) || ssh.contains(QStringLiteral("huawei"))) {
            device.osGuess = QStringLiteral("网络设备固件");
            return;
        }
        if (ssh.contains(QStringLiteral("openssh"))) {
            device.osGuess = QStringLiteral("Linux/Unix");
            return;
        }
    }

    // 自报信息优先，其次按开放端口特征推断，最后留空。
    // Advertised strings win; then port-signature heuristics; otherwise stay empty.
    if (ssdp.contains(QStringLiteral("windows")) || http.contains(QStringLiteral("win32"))
        || http.contains(QStringLiteral("microsoft-iis"))) {
        device.osGuess = QStringLiteral("Windows");
        return;
    }
    if (ssdp.contains(QStringLiteral("darwin")) || ssdp.contains(QStringLiteral("mac os"))) {
        device.osGuess = QStringLiteral("macOS");
        return;
    }
    if (ssdp.contains(QStringLiteral("openwrt")) || http.contains(QStringLiteral("openwrt"))
        || http.contains(QStringLiteral("router"))) {
        device.osGuess = QStringLiteral("OpenWrt");
        return;
    }
    if (http.contains(QStringLiteral("goahead")) || http.contains(QStringLiteral("boa"))
        || http.contains(QStringLiteral("miniupnp"))) {
        device.osGuess = QStringLiteral("嵌入式设备");
        return;
    }
    if (ssdp.contains(QStringLiteral("linux")) || http.contains(QStringLiteral("linux"))
        || http.contains(QStringLiteral("ubuntu")) || http.contains(QStringLiteral("debian"))
        || http.contains(QStringLiteral("nginx"))) {
        device.osGuess = QStringLiteral("Linux");
        return;
    }
    if (ssdp.contains(QStringLiteral("freebsd")) || ssdp.contains(QStringLiteral("synology"))
        || ssdp.contains(QStringLiteral("qnap"))) {
        device.osGuess = QStringLiteral("Linux/BSD NAS");
        return;
    }

    // 端口特征按「识别力强弱」排序：RDP 几乎只出现在 Windows；SSH+DNS 更像类 Unix；
    // SMB 在 Samba/NAS 上同样成立，所以放在最后当弱证据。
    // Ordered by discriminative power: RDP is Windows-only in practice, SSH+DNS reads as
    // Unix-like, and SMB exists on Samba/NAS too, so it is the weakest signal.
    if (ports.contains(QStringLiteral("rdp:3389"))) {
        device.osGuess = QStringLiteral("Windows");
        return;
    }
    if (ports.contains(QStringLiteral("ssh:22"))) {
        device.osGuess = QStringLiteral("Linux/Unix");
        return;
    }
    if (ports.contains(QStringLiteral("dns:53")) && ports.contains(QStringLiteral("smb:445"))) {
        device.osGuess = QStringLiteral("Linux (Samba/NAS)");
        return;
    }
    if (ports.contains(QStringLiteral("printer:9100")) || ports.contains(QStringLiteral("vnc:5900"))) {
        device.osGuess = QStringLiteral("嵌入式设备");
        return;
    }
    if (ports.contains(QStringLiteral("smb:445")) || ports.contains(QStringLiteral("netbios:139"))) {
        device.osGuess = QStringLiteral("Windows/SMB");
        return;
    }
    device.osGuess.clear();
}

} // namespace gdei
