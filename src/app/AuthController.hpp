// src/app/AuthController.hpp
// 认证控制器 / Authentication controller.
// 组合门户客户端与保活模块，向 QML 暴露状态与指令。
// Combines portal client + keep-alive; exposes state and commands to QML.
#ifndef GDEI_AUTH_CONTROLLER_HPP
#define GDEI_AUTH_CONTROLLER_HPP

#include <QObject>
#include <QString>

namespace gdei {

class ConfigStore;
class Logger;
class I18n;
class PortalClient;
class KeepAlive;

class AuthController : public QObject {
    Q_OBJECT
    Q_PROPERTY(int state READ state NOTIFY stateChanged)
    Q_PROPERTY(bool online READ online NOTIFY onlineChanged)
    Q_PROPERTY(bool keepAliveRunning READ keepAliveRunning NOTIFY keepAliveRunningChanged)
    Q_PROPERTY(QString lastMessage READ lastMessage NOTIFY lastMessageChanged)
    // 本次在线会话的起始时间（epoch ms）；未在线为 0。
    // Start of the current online session (epoch ms); zero while offline.
    Q_PROPERTY(qint64 onlineSinceMs READ onlineSinceMs NOTIFY onlineSinceChanged)
    // 最近一次在线探测的真实耗时；尚未探测过为 0。
    // Real end-to-end latency of the latest probe; zero until the first probe.
    Q_PROPERTY(int latencyMs READ latencyMs NOTIFY latencyChanged)
    Q_PROPERTY(int probeCount READ probeCount NOTIFY probeStatsChanged)
    Q_PROPERTY(int probeFailureCount READ probeFailureCount NOTIFY probeStatsChanged)

public:
    AuthController(ConfigStore* config, Logger* logger, I18n* i18n,
                   QObject* parent = nullptr);

    int state() const;
    bool online() const;
    bool keepAliveRunning() const;
    QString lastMessage() const;
    qint64 onlineSinceMs() const { return m_onlineSinceMs; }
    int latencyMs() const { return m_latencyMs; }
    int probeCount() const { return m_probeCount; }
    int probeFailureCount() const { return m_probeFailureCount; }

    Q_INVOKABLE void login();
    Q_INVOKABLE void logout();
    Q_INVOKABLE void refreshStatus();
    Q_INVOKABLE void startKeepAlive();
    Q_INVOKABLE void stopKeepAlive();

    // 内部桥接用只读访问器（不作为 QML 属性暴露）。
    // Read-only accessors for the internal event bridge; not exposed to QML.
    PortalClient* portal() const { return m_portal; }
    KeepAlive* keepAlive() const { return m_keep; }

signals:
    void stateChanged();
    void onlineChanged();
    void onlineSinceChanged();
    void latencyChanged();
    void probeStatsChanged();
    void keepAliveRunningChanged();
    void lastMessageChanged();
    void loginFinished(bool ok, QString message);
    // 单次只读探测结果（不上线），供上层决定是否需要恢复连接。
    // Per-probe result (read-only, no login) so callers can decide whether recovery is needed.
    void probeFinished(bool online, qint64 rttMs, QString reason);

private:
    ConfigStore* m_cfg;
    Logger* m_log;
    I18n* m_i18n;
    PortalClient* m_portal;
    KeepAlive* m_keep;
    QString m_lastMessage;
    qint64 m_onlineSinceMs = 0;
    int m_latencyMs = 0;
    int m_probeCount = 0;
    int m_probeFailureCount = 0;

    void setMessage(const QString& message);
};

} // namespace gdei

#endif // GDEI_AUTH_CONTROLLER_HPP
