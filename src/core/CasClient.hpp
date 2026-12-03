// src/core/CasClient.hpp
// 统一身份认证（CAS）客户端 / Unified identity (CAS) client.
//
// 依据 docs/CAS-PORTAL.md：本套部署不开放 `serviceValidate` 等票据校验端点，
// 因此不能像标准 CAS 客户端那样用 ticket 换属性，只能整链模拟浏览器：
//   外壳页(取 sign) → login2022(取 tokens/stamp/公钥) → POST /cas/login
//   → 跟随响应体里的 window.location.href → 门户回调建会话
//   → 调门户 tryLoginUserInfo 取 userId(学号) / userName(姓名)。
//
// 合规（docs/CAS-PORTAL.md §6）：口令只在内存中用于 RSA 加密后提交，不写日志、
// 不落盘；资料只取展示所需字段，身份证/手机/考生号等高敏感项一律不读。
// Password lives in memory only, is RSA-encrypted before submission, and is never
// logged. Only display-level identity fields are extracted.
#ifndef GDEI_CAS_CLIENT_HPP
#define GDEI_CAS_CLIENT_HPP

#include "core/Types.hpp"

#include <QObject>
#include <QString>
#include <QStringList>
#include <QUrl>
#include <QVariantMap>

class QNetworkAccessManager;
class QNetworkReply;

namespace gdei {

class ConfigStore;
class Logger;
class SessionCookieJar;

class CasClient : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool authenticated READ authenticated NOTIFY authenticatedChanged)
    Q_PROPERTY(QVariantMap profile READ profile NOTIFY profileChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    CasClient(ConfigStore* config, Logger* logger, QObject* parent = nullptr);

    bool busy() const;
    bool authenticated() const;
    QVariantMap profile() const;
    QString lastError() const;

    // 走完整浏览器链路登录统一身份认证 / Reproduce the full browser login chain.
    Q_INVOKABLE void login(const QString& account, const QString& password);
    // 复用已有会话重新拉取资料 / Re-fetch the profile on the existing session.
    Q_INVOKABLE void refreshProfile();
    // 只清本地状态，不调用 CAS 单点退出 / Clear local state without CAS single logout.
    Q_INVOKABLE void clearSession();

signals:
    void busyChanged();
    void authenticatedChanged();
    void profileChanged();
    void lastErrorChanged();
    void loginFinished(bool ok, const QString& message);

private:
    void setBusy(bool value);
    void setAuthenticated(bool value);
    void setLastError(const QString& value);
    void setProfile(const QVariantMap& value);
    void fail(const QString& message);
    void log(LogLevel level, const QString& message);
    QString decodeBody(const QByteArray& raw, const QByteArray& contentType) const;
    // CAS 请求的传输超时：比入网探测宽松，避免握手慢时被误判为失败。
    int casTimeoutMs() const;
    QString cookieValue(const QString& name) const;
    QUrl casUrl(const QString& path, const QString& query = QString()) const;
    QUrl portalUrl(const QString& path) const;

    void fetchShell();
    void onShellReply();
    void fetchForm();
    void onFormReply();
    void submitForm();
    void onSubmitReply();
    void follow(const QUrl& url, int hops);
    void onFollowReply();
    void fetchProfile(bool viaPost);
    void requestNextProfile();
    void onProfileReply();
    // 用落地门票直接换资料：POST /tryLoginUserInfo（会话由 /shiro-cas 建立）。
    void requestProfileWithTicket();
    void onTicketProfileReply();
    // 门户 SSO 兑换：/auth 预置会话 → cas/login?service=/shiro-cas
    //   → /shiro-cas?ticket → 建会话。
    void beginPortalSso();
    // 从 /shiro-cas 下发的 Authorization(JWT) Cookie 里取学号(sub)作兜底。
    void captureSsoIdentity();

    ConfigStore* m_cfg;
    Logger* m_log;
    QNetworkAccessManager* m_nam;
    SessionCookieJar* m_jar;

    bool m_busy = false;
    bool m_authenticated = false;
    QVariantMap m_profile;
    QString m_lastError;

    QString m_account;
    QString m_password;
    QString m_service;
    QString m_shellUrl;
    QString m_sign;
    QString m_tokens;
    QString m_stamp;
    QString m_publicKey;
    int m_hops = 0;
    // 落地门户的源（scheme://host），资料请求沿用它。
    QString m_portalBase;
    // 是否已建立 CAS 会话（TGC）。已建立后不能再走登录页，否则会被重定向。
    bool m_casSessionEstablished = false;
    // 是否已用落地 ticket 兑换过门户 Shiro 会话，防止重复兑换。
    bool m_redeemedTicket = false;
    // 落地时拿到的 CAS 门票，用于换门户资料（Authorization 头）。
    QString m_ticket;
    // /shiro-cas 成功时 JWT 里的学号（sub），作为 tryLoginUserInfo 失败时的兜底。
    QString m_ssoStudentId;
    QStringList m_profilePaths;
    int m_profileIndex = 0;
};

} // namespace gdei

#endif // GDEI_CAS_CLIENT_HPP
