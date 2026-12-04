// src/core/ConfigStore.hpp
// 配置持久化 / Persistent settings via QSettings.
// 口令仅在“记住密码”开启时经平台安全存储（SecretStore）保存，不明文写入 QSettings。
// Passwords go through the platform secure store (SecretStore) only when
// "remember password" is on; they are never written to QSettings in plaintext.
#ifndef GDEI_CONFIG_STORE_HPP
#define GDEI_CONFIG_STORE_HPP

#include "core/Types.hpp"
#include "core/Constants.hpp"

#include <QObject>
#include <QString>

namespace gdei {

class ConfigStore : public QObject {
    Q_OBJECT

    Q_PROPERTY(QString username READ username WRITE setUsername NOTIFY usernameChanged)
    Q_PROPERTY(QString password READ password WRITE setPassword NOTIFY passwordChanged)
    Q_PROPERTY(bool rememberPassword READ rememberPassword WRITE setRememberPassword NOTIFY rememberPasswordChanged)
    Q_PROPERTY(bool autoLogin READ autoLogin WRITE setAutoLogin NOTIFY autoLoginChanged)
    Q_PROPERTY(int lang READ lang WRITE setLang NOTIFY langChanged)
    // 外观主题：0 跟随系统 / 1 浅色 / 2 深色。
    // Appearance theme: 0 follow system, 1 light, 2 dark.
    Q_PROPERTY(int themeMode READ themeMode WRITE setThemeMode NOTIFY themeModeChanged)
    // 深色配色方案：0=A 暖石墨 / 1=B 冷岩灰 / 2=C OLED 纯黑 / 3=D 深海蓝 / 4=E 靛夜。
    // Dark palette scheme: 0=A warm graphite, 1=B cool slate, 2=C OLED black,
    // 3=D deep sea, 4=E indigo night.
    Q_PROPERTY(int darkScheme READ darkScheme WRITE setDarkScheme NOTIFY darkSchemeChanged)
    // 日间配色方案：0=A 云白 / 1=B 暖砂 / 2=C 冷灰 / 3=D 青瓷 / 4=E 藕粉。
    // Light palette scheme: 0=cloud white, 1=warm sand, 2=cool gray,
    // 3=celadon, 4=lotus.
    Q_PROPERTY(int lightScheme READ lightScheme WRITE setLightScheme NOTIFY lightSchemeChanged)
    Q_PROPERTY(QString host READ host WRITE setHost NOTIFY hostChanged)
    Q_PROPERTY(QString ip READ ip WRITE setIp NOTIFY ipChanged)
    Q_PROPERTY(QString nasip READ nasip WRITE setNasip NOTIFY nasipChanged)
    Q_PROPERTY(bool allowInsecureSsl READ allowInsecureSsl WRITE setAllowInsecureSsl NOTIFY allowInsecureSslChanged)
    Q_PROPERTY(int keepaliveMinSec READ keepaliveMinSec WRITE setKeepaliveMinSec NOTIFY keepaliveMinSecChanged)
    Q_PROPERTY(int keepaliveMaxSec READ keepaliveMaxSec WRITE setKeepaliveMaxSec NOTIFY keepaliveMaxSecChanged)
    Q_PROPERTY(int offlineFailThreshold READ offlineFailThreshold WRITE setOfflineFailThreshold NOTIFY offlineFailThresholdChanged)
    Q_PROPERTY(int connectTimeoutMs READ connectTimeoutMs WRITE setConnectTimeoutMs NOTIFY connectTimeoutMsChanged)
    Q_PROPERTY(int probeTimeoutMs READ probeTimeoutMs WRITE setProbeTimeoutMs NOTIFY probeTimeoutMsChanged)
    Q_PROPERTY(QString probeUrl READ probeUrl WRITE setProbeUrl NOTIFY probeUrlChanged)
    Q_PROPERTY(QString healthUrl READ healthUrl WRITE setHealthUrl NOTIFY healthUrlChanged)
    Q_PROPERTY(QString requestEncoding READ requestEncoding WRITE setRequestEncoding NOTIFY requestEncodingChanged)
    // 内网发现：本机昵称与「登录后自动开始发现」开关。
    // LAN discovery: local nickname and the auto-start-after-sign-in switch.
    Q_PROPERTY(QString discoverNickname READ discoverNickname WRITE setDiscoverNickname NOTIFY discoverNicknameChanged)
    Q_PROPERTY(bool discoverAutoStart READ discoverAutoStart WRITE setDiscoverAutoStart NOTIFY discoverAutoStartChanged)
    // 验证码 OCR 侧车总开关；关闭后即使运行时可用也不识别，保持纯手输。
    // Master switch for the captcha OCR sidecar; off keeps manual entry only.
    Q_PROPERTY(bool ocrEnabled READ ocrEnabled WRITE setOcrEnabled NOTIFY ocrEnabledChanged)

public:
    explicit ConfigStore(QObject* parent = nullptr);

    QString username() const;
    QString password() const;
    bool rememberPassword() const;
    bool autoLogin() const;
    int lang() const;
    int themeMode() const;
    int darkScheme() const;
    int lightScheme() const;
    QString host() const;
    QString ip() const;
    QString nasip() const;
    bool allowInsecureSsl() const;
    int keepaliveMinSec() const;
    int keepaliveMaxSec() const;
    int offlineFailThreshold() const;
    int connectTimeoutMs() const;
    int probeTimeoutMs() const;
    QString probeUrl() const;
    QString healthUrl() const;
    QString requestEncoding() const;
    QString discoverNickname() const;
    bool discoverAutoStart() const;
    bool ocrEnabled() const;

    void setUsername(const QString& v);
    void setPassword(const QString& v);
    void setRememberPassword(bool v);
    void setAutoLogin(bool v);
    void setLang(int v);
    void setThemeMode(int v);
    void setDarkScheme(int v);
    void setLightScheme(int v);
    void setHost(const QString& v);
    // 从整串 URL / 主机名提取纯主机名（域名或 IPv4），剥离 scheme、路径、查询与端口；
    // 非法返回空串。供本地档案层与 UI 复用。
    // Extract a bare hostname/IPv4 from a pasted URL; invalid input returns empty.
    static QString normalizeHost(const QString& v);
    void setIp(const QString& v);
    void setNasip(const QString& v);
    void setAllowInsecureSsl(bool v);
    void setKeepaliveMinSec(int v);
    void setKeepaliveMaxSec(int v);
    void setOfflineFailThreshold(int v);
    void setConnectTimeoutMs(int v);
    void setProbeTimeoutMs(int v);
    void setProbeUrl(const QString& v);
    void setHealthUrl(const QString& v);
    void setRequestEncoding(const QString& v);
    void setDiscoverNickname(const QString& v);
    void setDiscoverAutoStart(bool v);
    void setOcrEnabled(bool v);

    Q_INVOKABLE void load();
    // 返回是否成功落盘（含口令安全存储），供 UI 显示保存结果。
    Q_INVOKABLE bool save();
    // 恢复出厂默认设置：复位全部全局选项、清除已保存口令与自有配置键，
    // 保留 localProfiles 设备配置组。返回是否成功落盘。
    // Restore factory defaults: reset all global options, drop the stored
    // password and owned settings keys, keep the localProfiles group.
    Q_INVOKABLE bool resetToDefaults();
    // 仅清除身份凭据（用户名 / 口令 / 记住密码 / 自动登录），保留服务器地址、语言、
    // 保活与超时等网络及偏好配置；清安全存储口令并落盘。返回是否成功落盘。
    // Clear only identity credentials (username/password/remember/auto-login),
    // keep host, language, keep-alive and timeout settings; drop the stored secret
    // and persist. Returns whether persistence succeeded.
    Q_INVOKABLE bool clearCredentials();

    // 系统是否处于深色外观（Windows 读注册表；其他平台回退 Qt 配色提示）。
    // Whether the OS appearance is dark (Windows registry; fallback to Qt hints elsewhere).
    Q_INVOKABLE bool systemDark() const;

signals:
    void usernameChanged();
    void passwordChanged();
    void rememberPasswordChanged();
    void autoLoginChanged();
    void langChanged();
    void themeModeChanged();
    void darkSchemeChanged();
    void lightSchemeChanged();
    void hostChanged();
    void ipChanged();
    void nasipChanged();
    void allowInsecureSslChanged();
    void keepaliveMinSecChanged();
    void keepaliveMaxSecChanged();
    void offlineFailThresholdChanged();
    void connectTimeoutMsChanged();
    void probeTimeoutMsChanged();
    void probeUrlChanged();
    void healthUrlChanged();
    void requestEncodingChanged();
    void discoverNicknameChanged();
    void discoverAutoStartChanged();
    void ocrEnabledChanged();

private:
    QString m_username;
    QString m_password;        // 内存中的明文，不落盘 / plaintext in memory only
    bool m_rememberPassword = false;
    bool m_autoLogin = false;
    bool m_allowInsecureSsl = false;
    Lang m_lang = Lang::ZhCN;
    int m_themeMode = 0;   // 0 system / 1 light / 2 dark
    int m_darkScheme = 0;  // 0 A / 1 B / 2 C / 3 D / 4 E
    int m_lightScheme = 0; // 0 A / 1 B / 2 C / 3 D / 4 E
    QString m_host;
    QString m_ip;
    QString m_nasip;
    int m_keepaliveMinSec = constants::KEEPALIVE_MIN_SEC;
    int m_keepaliveMaxSec = constants::KEEPALIVE_MAX_SEC;
    int m_offlineFailThreshold = constants::OFFLINE_FAIL_THRESHOLD;
    int m_connectTimeoutMs = constants::CONNECT_TIMEOUT_MS;
    int m_probeTimeoutMs = constants::PROBE_TIMEOUT_MS;
    QString m_probeUrl = constants::NCSI_URL;
    QString m_healthUrl = constants::HEALTH_URL;
    QString m_requestEncoding = QStringLiteral("AUTO");
    QString m_discoverNickname;
    bool m_discoverAutoStart = true;
    bool m_ocrEnabled = true;
};

} // namespace gdei

#endif // GDEI_CONFIG_STORE_HPP
