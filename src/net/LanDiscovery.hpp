// src/net/LanDiscovery.hpp
// 内网发现引擎 / LAN discovery engine — 100% 去中心化，无服务端、无数据库、无全网扫描。
// Decentralised by design: no server, no database, no subnet sweeping.
//
// 三条通道 / Three channels:
//   A. mDNS(224.0.0.251:5353)  名称采集 + 自身服务广播 / name harvesting + self advertising
//   B. GDEI 心跳(UDP 47820 广播) 对端自报昵称/主机名/班级 / peer self-reported identity
//   C. Portal 前 UDP 53 (DNS 形状包) 未认证时唯一放行的通道 / the only path before portal auth
//
// 可信度 / Trust model:
//   只有跑本客户端并通过上述通道自报身份（deviceId）的设备标记为 trusted；
//   仅靠 ARP / NetBIOS / 反向 DNS / 其它 mDNS 主机名识别出的设备一律 trusted=false，
//   即「非可信节点」——看得见但无法验证身份，UI 必须显性提示。
#ifndef GDEI_LAN_DISCOVERY_HPP
#define GDEI_LAN_DISCOVERY_HPP

#include <QDateTime>
#include <QHash>
#include <QHostAddress>
#include <QList>
#include <QNetworkInterface>
#include <QObject>
#include <QSet>
#include <QString>
#include <QStringList>
#include <QTimer>

#include "net/ServiceProbe.hpp"

QT_BEGIN_NAMESPACE
class QDnsLookup;
class QNetworkDatagram;
class QUdpSocket;
QT_END_NAMESPACE

namespace gdei {

namespace dns {
class Message;
}

class SsdpProbe;

// 设备名称来源优先级：数值越大越可信 / Name-source priority, higher wins.
namespace DiscoveryPriority {
constexpr int None = 0;
constexpr int ArpTable = 10;   // 邻居表，只有 IP/MAC
constexpr int ReverseDns = 40; // 反向 DNS PTR
constexpr int Nbns = 70;       // NetBIOS 计算机名
constexpr int Ssdp = 80;       // UPnP 描述里的 friendlyName
constexpr int Mdns = 90;       // mDNS 主机名
constexpr int Heartbeat = 100; // 本客户端自报昵称/主机名
} // namespace DiscoveryPriority

struct LanDevice {
    QString ip;
    QHostAddress address;
    QString mac;
    QString deviceId; // 仅本客户端节点有值 / Only GDEI peers carry this.
    QString nickname;
    QString hostname;
    QString classId;
    QString model;
    QString displayName = QStringLiteral("未知");
    QStringList services;
    QStringList sources;
    quint16 servicePort = 0;
    int namePriority = DiscoveryPriority::None;
    QDateTime firstSeen;
    QDateTime lastSeen;
    bool online = true;
    bool self = false;
    // 可信节点：身份经本客户端通道自报（GDEI 节点）。
    // Trusted: identity self-reported over one of our channels.
    bool trusted = false;

    // ── 补充档案信息 / Extra profile info ──
    QString vendor;          // OUI 厂商 / vendor from MAC OUI.
    QString workgroup;       // NetBIOS 工作组或域 / workgroup or domain.
    QStringList nbNames;     // NetBIOS 全名称表 / full NetBIOS name table.
    QStringList openServices;// "http:80" 形式开放端口 / open ports as service:port.
    QString httpServer;      // HTTP Server 头 / HTTP Server header.
    QString httpTitle;       // HTTP 页面标题（常含型号）/ HTML title, often the model.
    QString tlsCn;           // TLS 证书 CN / certificate common name.
    QString ssdpServer;      // SSDP SERVER 头 / SSDP SERVER header.
    QString ssdpLocation;    // UPnP 描述地址 / description URL.
    QString ssdpModel;       // UPnP 型号 / UPnP model.
    QString ssdpManufacturer;// UPnP 厂商 / UPnP manufacturer.
    QString osGuess;         // 推断系统 / inferred OS.
    // ── 对端自报（仅本 App 节点） / peer self-report, GDEI peers only ──
    QString peerOs;          // 对端系统全名 / peer OS name
    QString peerArch;        // 对端 CPU 架构 / peer arch
    QString appVersion;      // 对端客户端版本 / peer client version
    QStringList peerMacs;    // 对端自报 MAC 列表 / MACs reported by peer
    QString peerIfaces;      // 对端网卡清单 / peer interface list
    qint64 peerUptimeSec = -1;  // 对端运行时长 / peer uptime
    QString capabilities;    // 对端能力标记 / peer capabilities
    QString sshBanner;       // SSH/FTP 服务横幅 / service banner
    // 账号指纹：对端自报的不可逆标签，仅用于「是不是同一账号的设备」。
    // Account tag: opaque label the peer declares, used only for same-account grouping.
    QString accountTag;
    // 命中本机账号指纹：这是一台用同一账号登录的设备（自述，未经签名）。
    // Matches our own account tag: same-account device (self-declared, unsigned).
    bool accountOwned = false;
    bool isGateway = false;  // 本机默认网关 / local default gateway.
    bool profiled = false;   // 已完成一次端口探测 / port probe completed.

    bool hasName() const { return namePriority > DiscoveryPriority::ArpTable; }
    bool isUntrusted() const { return !trusted && !self; }
};

class LanDiscovery : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool running READ isRunning NOTIFY runningChanged)
    Q_PROPERTY(bool preAuthChannelActive READ preAuthChannelActive NOTIFY channelChanged)
    Q_PROPERTY(QString preAuthChannelError READ preAuthChannelError NOTIFY channelChanged)
    Q_PROPERTY(int deviceCount READ deviceCount NOTIFY deviceCountChanged)
    Q_PROPERTY(QString localDeviceId READ localDeviceId CONSTANT)
    Q_PROPERTY(QString localAddressSummary READ localAddressSummary NOTIFY localAddressChanged)

public:
    struct Config {
        QString deviceId;   // 32 位 hex；空则按机器指纹推导
        QString nickname;   // 用户昵称，可空
        QString classId;    // 班级 ID，仅本地比对，不落库
        // 账号指纹（HMAC-SHA256(口令, 学号) 前 16 位十六进制）：不泄露学号、不可反查。
        // Account tag: HMAC-SHA256(password, student-id), first 16 hex; never reveals the id.
        QString accountTag;
        QString hostName;   // 空则取 QSysInfo::machineHostName()
        quint16 heartbeatPort = 47820;
        quint16 mdnsPort = 5353;
        quint16 portalPort = 53;

        bool enableMdns = true;
        bool enableHeartbeat = true;
        bool enablePortalChannel = true;
        bool enableNbns = true;
        bool enableArpTable = true;
        bool enableReverseDns = false;
        // 端口探测与 UPnP 描述：只针对已发现主机，可整体关闭。
        // Port probe and UPnP description for already-known hosts; can be disabled.
        bool enableServiceProbe = true;
        bool enableSsdp = true;
        int serviceProbeIntervalMs = 300000; // 单机冷却 5 分钟 / per-host cooldown.
        int ssdpIntervalMs = 60000;          // UPnP 重复探测间隔 / SSDP repeat interval.

        int heartbeatIntervalMs = 30000;
        int deviceTimeoutMs = 90000;
        int removeAfterTimeouts = 3;

        // 仅调试：把本机地址也当作对端，便于单机双进程对测。
        // Debug only: accept local addresses as peers.
        bool debugAcceptLoopback = false;
    };

    explicit LanDiscovery(QObject* parent = nullptr);
    ~LanDiscovery() override;

    void configure(const Config& cfg);
    Config config() const { return m_cfg; }

    bool start();
    void stop();

    bool isRunning() const { return m_running; }
    bool preAuthChannelActive() const { return m_portalActive; }
    QString preAuthChannelError() const { return m_portalError; }
    QString localDeviceId() const { return m_cfg.deviceId; }
    QString localAddressSummary() const { return m_localSummary; }
    int deviceCount() const { return m_devices.size(); }

    QList<LanDevice> devices() const { return m_devices.values(); }

    void setNickname(const QString& nickname);
    void setClassId(const QString& classId);
    // 设置/清除账号指纹；运行中即时生效并重播身份。
    // Set or clear the account tag; takes effect immediately while running.
    void setAccountTag(const QString& tag);

signals:
    void deviceAdded(const gdei::LanDevice& device);
    void deviceChanged(const gdei::LanDevice& device);
    void deviceRemoved(const QString& ip);
    void runningChanged();
    void deviceCountChanged();
    void channelChanged();
    void localAddressChanged();
    void logMessage(const QString& line);

private slots:
    void onHeartbeatReadyRead();
    void onMdnsReadyRead();
    void onPortalReadyRead();
    void onProbeReadyRead();
    void sendHeartbeat();
    void queryMdns();
    void sweepDevices();
    void pollNeighbors();
    void probeUnknownNames();
    void flushChanges();
    void pumpReverseDns();

private:
    struct HostAggregate {
        QStringList services;
        QString model;
        quint16 port = 0;
    };

    struct PeerIdentity {
        QString id;
        QString host;
        QString nick;
        QString classId;
        QString model;
        quint16 port = 0;
        // v2 自报扩展：对端把「自己知道的一切」都报出来（只走本 App 通道）。
        // v2 self-report: the peer declares everything it knows, appchannel only.
        QString os;          // 系统全名 / pretty product name
        QString arch;        // CPU 架构 / kernel arch
        QString appVersion;  // 客户端版本 / client version
        QString primaryMac;  // 主网卡 MAC
        QStringList macs;    // 全部 MAC / all MAC addresses
        QString ifaces;      // 网卡清单 name|ip|mac|type，逗号分隔
        qint64 uptimeSec = -1;      // 运行时长 / process uptime
        QString capabilities;       // 能力标记 / capability flags
        QString accountTag;         // 账号指纹 / account tag
        bool valid = false;
    };

    bool setupHeartbeat();
    bool setupMdns();
    bool setupPortalChannel();
    bool setupProbeSocket();
    void refreshLocalInterfaces();
    void closeSockets();

    void handleIdentityPayload(const QHostAddress& from, const QByteArray& payload,
                               const QString& sourceKey, int priority);
    void handleMdnsDatagram(const QNetworkDatagram& datagram);
    void handlePortalDatagram(const QNetworkDatagram& datagram);
    void answerMdnsQuery(const QNetworkDatagram& datagram, const dns::Message& message);
    void sendPortalProbe();

    LanDevice* deviceFor(const QHostAddress& addr);
    void applyIdentity(const QHostAddress& from, const PeerIdentity& peer,
                       const QString& sourceKey, int priority);
    void offerName(LanDevice& device, int priority, const QString& name, const QString& sourceKey);
    void markDirty(const QString& ip, bool isNew = false);
    bool ignoreSender(const QHostAddress& from) const;
    // 该地址是否落在本机任一非隧道网段内 / Inside one of our non-tunnel subnets?
    bool inLocalSubnet(const QHostAddress& addr) const;

    PeerIdentity localIdentity() const;
    // withMac 为 false 时不带 MAC / 网卡清单（心跳广播用），为 true 时才带（仅应答查询时用）。
    // withMac=false keeps MACs out of the 30s beacon; they travel only in query answers.
    QByteArray identityBlob(bool withMac) const;
    QStringList identityTxtChunks(bool withMac) const;
    static PeerIdentity parseIdentity(const QByteArray& blob);
    static PeerIdentity parseIdentityTxt(const QStringList& chunks);
    QString mdnsInstanceName() const;
    QString mdnsHostServiceName() const;

    void scheduleReverseLookup(const QString& ip);

    // ── 档案增强 / Profile enrichment ──
    void queueProfiles();
    void onServiceFinished(const QString& ip, const QList<gdei::ServiceHit>& hits);
    void onSsdpFound(const QString& ip, const QString& server, const QString& location,
                     const QString& deviceType, const QString& usn);
    void onSsdpDescribed(const QString& ip, const QString& friendlyName,
                         const QString& modelName, const QString& manufacturer,
                         const QString& modelNumber);
    void inferOs(LanDevice& device) const;
    void refreshGateway();

    Config m_cfg;
    bool m_running = false;
    bool m_portalActive = false;
    QString m_portalError;
    QString m_localSummary;

    QUdpSocket* m_beat = nullptr;
    QUdpSocket* m_mdns = nullptr;
    QUdpSocket* m_portal = nullptr;
    QUdpSocket* m_probe = nullptr;

    QTimer m_heartbeatTimer;
    QTimer m_mdnsTimer;
    QTimer m_sweepTimer;
    QTimer m_neighborTimer;
    QTimer m_probeTimer;
    QTimer m_flushTimer;
    QTimer m_ptrTimer;

    QHash<QString, LanDevice> m_devices; // ip -> device
    QHash<QString, HostAggregate> m_hostAgg;
    QHash<QString, QString> m_instanceHost;

    QSet<QString> m_localIps;
    // 本机非隧道网段的 (网络地址, 掩码)，用于把发现限制在同网段内。
    // Non-tunnel local subnets as (network, mask); keeps discovery on-subnet.
    QList<QPair<quint32, quint32>> m_localNets;
    QSet<QString> m_joinedInterfaces;
    QList<QHostAddress> m_broadcastTargets;
    QList<QNetworkInterface> m_multicastInterfaces;
    QHash<QString, QString> m_macByIp;
    QHostAddress m_primaryIp;
    QSet<QString> m_dirty;
    QSet<QString> m_newcomers;

    QHash<quint16, QString> m_pendingNbns;
    QHash<QString, int> m_nbnsTries;
    QSet<QString> m_ptrTried;
    QStringList m_ptrQueue;
    QHash<QString, QDnsLookup*> m_ptrInFlight;

    // 档案增强 / Profile enrichment.
    ServiceProbe* m_serviceProbe = nullptr;
    SsdpProbe* m_ssdpProbe = nullptr;
    QTimer m_ssdpTimer;
    QHash<QString, qint64> m_profiledAt; // ip -> 上次端口探测时间 / last probe time.
    QString m_gatewayIp;
    qint64 m_startMsec = 0; // start() 时刻，用于自报运行时长 / for uptime self-report.

    quint16 m_seq = 0;
    qint64 m_lastMdnsAnswerMs = 0;
    qint64 m_lastPortalAnswerMs = 0;
};

} // namespace gdei

// 供信号跨线程/排队连接使用 / Allows queued signal connections to carry the struct.
Q_DECLARE_METATYPE(gdei::LanDevice)

#endif // GDEI_LAN_DISCOVERY_HPP
