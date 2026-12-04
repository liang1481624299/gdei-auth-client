// src/app/LanDiscoveryController.hpp
// 内网发现控制器 / LAN discovery controller: exposes the discovery engine to QML.
// QML 只读列表与可信度标记；启动/停止、过滤、可信查询走 C++ 门面。
// QML only reads the list and trust flags; start/stop and filtering stay in C++.
#ifndef GDEI_LAN_DISCOVERY_CONTROLLER_HPP
#define GDEI_LAN_DISCOVERY_CONTROLLER_HPP

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QTimer>

#include "net/LanDiscovery.hpp"

namespace gdei {

class Logger;

class LanDiscoveryController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(bool portalChannelActive READ portalChannelActive NOTIFY channelChanged)
    Q_PROPERTY(QString portalChannelError READ portalChannelError NOTIFY channelChanged)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY devicesChanged)
    Q_PROPERTY(int totalCount READ totalCount NOTIFY countsChanged)
    Q_PROPERTY(int trustedCount READ trustedCount NOTIFY countsChanged)
    Q_PROPERTY(int untrustedCount READ untrustedCount NOTIFY countsChanged)
    Q_PROPERTY(int filterMode READ filterMode WRITE setFilterMode NOTIFY filterModeChanged)
    Q_PROPERTY(QString localAddress READ localAddress NOTIFY channelChanged)
    Q_PROPERTY(QString localDeviceId READ localDeviceId CONSTANT)
    // 引擎默认心跳广播间隔（协议常量，非界面写死值）。
    // Default beacon interval from the engine config (a protocol constant).
    Q_PROPERTY(int heartbeatIntervalSec READ heartbeatIntervalSec CONSTANT)
    Q_PROPERTY(int deviceTimeoutSec READ deviceTimeoutSec CONSTANT)
    // 本机昵称：会随身份广播出去，也是「设备」页补齐名字的首选来源。
    // Local nickname: broadcast with the identity and the first choice for device names.
    Q_PROPERTY(QString nickname READ nickname NOTIFY nicknameChanged)
    // 是否已具备账号指纹（未登录时为空，无法判定「我的设备」）。
    // Whether an account tag exists; empty before sign-in, so ownership stays unknown.
    Q_PROPERTY(bool accountTagReady READ accountTagReady NOTIFY accountTagChanged)

public:
    // 过滤模式 / Filter modes.
    enum FilterMode {
        FilterAll = 0,      // 全部节点
        FilterTrusted = 1,  // 仅可信节点
        FilterUntrusted = 2 // 仅非可信节点
    };
    Q_ENUM(FilterMode)

    explicit LanDiscoveryController(Logger* logger, QObject* parent = nullptr);

    bool running() const;
    bool portalChannelActive() const;
    QString portalChannelError() const;
    QVariantList devices() const { return m_devices; }
    int totalCount() const { return m_totalCount; }
    int trustedCount() const { return m_trustedCount; }
    int untrustedCount() const { return m_untrustedCount; }
    int filterMode() const { return m_filterMode; }
    QString localAddress() const;
    QString localDeviceId() const;
    int heartbeatIntervalSec() const;
    int deviceTimeoutSec() const;
    QString nickname() const { return m_nickname; }
    bool accountTagReady() const { return !m_accountTag.isEmpty(); }

    // 全量设备快照：供合并层按 MAC/IP 精确匹配，QML 不需要它。
    // Full device snapshot for the merge layer; QML never needs it.
    QList<LanDevice> rawDevices() const { return m_raw; }

    void setFilterMode(int mode);

    // 启动/停止发现 / Start and stop discovery.
    Q_INVOKABLE void start();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void toggle();
    // 重新扫描：停一下再启动，清掉当前会话内的旧节点。
    // Rescan: stop then start, dropping stale in-memory nodes.
    Q_INVOKABLE void restart();
    // 设置本机昵称（空串表示不广播昵称）/ Set the local nickname; empty means none.
    Q_INVOKABLE void setNickname(const QString& nickname);
    // 由账号与口令推导账号指纹（HMAC-SHA256，前 16 位十六进制）。
    // Derive the account tag from credentials (HMAC-SHA256, first 16 hex chars).
    Q_INVOKABLE void setAccount(const QString& account, const QString& password);
    Q_INVOKABLE void clearAccount();
    // 该 IP 是否为可信节点（身份经本客户端通道自报）。
    // Whether the given IP is a trusted node (identity self-reported over our channels).
    Q_INVOKABLE bool isTrusted(const QString& ip) const;

signals:
    void runningChanged();
    void channelChanged();
    void devicesChanged();
    void countsChanged();
    void filterModeChanged();
    void nicknameChanged();
    void accountTagChanged();

private slots:
    void scheduleRebuild();
    void rebuild();

private:
    static int ipOrder(const QString& ip);
    // 指纹落地：运行中直接改引擎，未运行则写入待启动配置。
    // Apply the tag: live engine when running, pending config otherwise.
    void applyAccountTag(const QString& tag);

    LanDiscovery m_engine;
    Logger* m_logger;
    QTimer m_rebuildTimer;
    QVariantList m_devices;
    QList<LanDevice> m_raw; // 全量快照，供计数与查询 / Full snapshot for counts and lookups.
    int m_totalCount = 0;
    int m_trustedCount = 0;
    int m_untrustedCount = 0;
    int m_filterMode = FilterAll;
    QString m_nickname;
    QString m_accountTag;
};

} // namespace gdei

#endif // GDEI_LAN_DISCOVERY_CONTROLLER_HPP
