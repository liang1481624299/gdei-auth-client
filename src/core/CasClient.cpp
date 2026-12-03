// src/core/CasClient.cpp
#include "core/CasClient.hpp"

#include "core/BodyDecoder.hpp"
#include "core/CasRsa.hpp"
#include "core/ConfigStore.hpp"
#include "core/Constants.hpp"
#include "core/Logger.hpp"
#include "core/SessionCookieJar.hpp"

#include <QDateTime>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonValue>
#include <QCryptographicHash>
#include <QNetworkAccessManager>
#include <QNetworkCookie>
#include <QNetworkProxy>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>
#include <QStringDecoder>
#include <QUrlQuery>
#include <QVariantMap>

namespace gdei {
namespace {

// ---- 页面解析辅助 / Page parsing helpers ----

// 取 <input name="X" ... value="Y"> 的 value；属性顺序不固定。
QString inputValue(const QString& html, const QString& field)
{
    static const QRegularExpression tagRe(QStringLiteral("<input\\b[^>]*>"),
                                          QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression nameRe(QStringLiteral("name\\s*=\\s*[\"']([^\"']*)[\"']"),
                                           QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression valueRe(QStringLiteral("value\\s*=\\s*[\"']([^\"']*)[\"']"),
                                            QRegularExpression::CaseInsensitiveOption);

    auto it = tagRe.globalMatch(html);
    while (it.hasNext()) {
        const QString tag = it.next().captured(0);
        const auto nameMatch = nameRe.match(tag);
        if (!nameMatch.hasMatch() || nameMatch.captured(1).compare(field, Qt::CaseInsensitive) != 0)
            continue;
        const auto valueMatch = valueRe.match(tag);
        return valueMatch.hasMatch() ? valueMatch.captured(1) : QString();
    }
    return QString();
}

// 外壳页里的会话级 sign（实测为 24 位十六进制；放宽到 16~64 位以兼容其他部署）。
QString extractSign(const QString& html)
{
    static const QRegularExpression patterns[] = {
        QRegularExpression(QStringLiteral("sign=([0-9a-fA-F]{16,64})&")),
        QRegularExpression(QStringLiteral("[\"']sign[\"']\\s*[:=]\\s*[\"']([0-9a-fA-F]{16,64})[\"']")),
        QRegularExpression(QStringLiteral("sign\\s*=\\s*[\"']([0-9a-fA-F]{16,64})[\"']")),
    };
    for (const auto& re : patterns) {
        const auto m = re.match(html);
        if (m.hasMatch())
            return m.captured(1).toLower();
    }
    return QString();
}

// 前向声明：定义位于本匿名命名空间靠后位置。
QString unescapeHtml(QString text);

// 表单里 name="service" 的 radio 中被 checked 那一条的 value。
// 实测「门户」那条的值本身就是一整串 CAS 地址，POST 必须原样提交它。
QString extractCheckedService(const QString& html)
{
    static const QRegularExpression tagRe(QStringLiteral("<input\\b[^>]*>"),
                                          QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression checkedRe(QStringLiteral("\\bchecked\\b"),
                                              QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression valueRe(QStringLiteral("value\\s*=\\s*[\"']([^\"']*)[\"']"),
                                            QRegularExpression::CaseInsensitiveOption);

    auto it = tagRe.globalMatch(html);
    while (it.hasNext()) {
        const QString tag = it.next().captured(0);
        if (!tag.contains(QStringLiteral("service"), Qt::CaseInsensitive))
            continue;
        if (!checkedRe.match(tag).hasMatch())
            continue;
        const auto valueMatch = valueRe.match(tag);
        if (valueMatch.hasMatch())
            return unescapeHtml(valueMatch.captured(1));
    }
    return QString();
}

// 登录表单内嵌的 RSA 公钥（1024 位，Base64 的 SubjectPublicKeyInfo）。
QString extractPublicKey(const QString& html)
{
    static const QRegularExpression re(QStringLiteral("(MIGfMA0[A-Za-z0-9+/]{80,}={0,2})"));
    const auto m = re.match(html);
    return m.hasMatch() ? m.captured(1) : QString();
}

QString unescapeHtml(QString text)
{
    text.replace(QStringLiteral("&amp;"), QStringLiteral("&"));
    text.replace(QStringLiteral("&#38;"), QStringLiteral("&"));
    text.replace(QStringLiteral("&quot;"), QStringLiteral("\""));
    return text;
}

// 追踪用：把 URL 里的 ticket 中间部分打码，避免整张一次性票据进日志。
QString masked(QString url)
{
    static const QRegularExpression re(QStringLiteral("(ticket=[^&]{0,8})[^&]*"));
    url.replace(re, QStringLiteral("\\1…"));
    return url;
}

QString pageTitle(const QString& body)
{
    static const QRegularExpression re(QStringLiteral("<title>([^<]{0,80})</title>"),
                                       QRegularExpression::CaseInsensitiveOption);
    const auto m = re.match(body);
    return m.hasMatch() ? m.captured(1).trimmed() : QString();
}

// 成功跳转写在响应体的 JS 里，不在 302 响应头。CAS 各跳的写法不统一，
// 常见有 window.location.href / location.replace / document.location / meta refresh。
QString redirectTarget(const QString& body)
{
    static const QRegularExpression primary(
        QStringLiteral("window\\.location\\.href\\s*=\\s*[\"']([^\"']+)[\"']"));
    static const QRegularExpression secondary(
        QStringLiteral("location\\.(?:replace|assign)\\(\\s*[\"']([^\"']+)[\"']\\s*\\)"));
    static const QRegularExpression tertiary(
        QStringLiteral("(?:document|self|top)\\.location(?:\\.href)?\\s*=\\s*[\"']([^\"']+)[\"']"));
    static const QRegularExpression metaRefresh(
        QStringLiteral("http-equiv=[\"']refresh[\"'][^>]*content=[\"'][^\"']*url=([^\"'>\\s]+)"),
        QRegularExpression::CaseInsensitiveOption);

    if (const auto m = primary.match(body); m.hasMatch())
        return unescapeHtml(m.captured(1));
    if (const auto m = secondary.match(body); m.hasMatch())
        return unescapeHtml(m.captured(1));
    if (const auto m = tertiary.match(body); m.hasMatch())
        return unescapeHtml(m.captured(1));
    if (const auto m = metaRefresh.match(body); m.hasMatch())
        return unescapeHtml(m.captured(1));
    return QString();
}

} // namespace

CasClient::CasClient(ConfigStore* config, Logger* logger, QObject* parent)
    : QObject(parent), m_cfg(config), m_log(logger)
{
    m_nam = new QNetworkAccessManager(this);
    m_jar = new SessionCookieJar(this);
    m_nam->setCookieJar(m_jar);
    // 统一认证是公网 HTTPS，不经过任何代理；显式关掉，避免系统代理把请求拖到超时。
    m_nam->setProxy(QNetworkProxy::NoProxy);
}

bool CasClient::busy() const { return m_busy; }
bool CasClient::authenticated() const { return m_authenticated; }
QVariantMap CasClient::profile() const { return m_profile; }
QString CasClient::lastError() const { return m_lastError; }

void CasClient::setBusy(bool value)
{
    if (m_busy == value) return;
    m_busy = value;
    emit busyChanged();
}

void CasClient::setAuthenticated(bool value)
{
    if (m_authenticated == value) return;
    m_authenticated = value;
    emit authenticatedChanged();
}

void CasClient::setLastError(const QString& value)
{
    if (m_lastError == value) return;
    m_lastError = value;
    emit lastErrorChanged();
}

void CasClient::setProfile(const QVariantMap& value)
{
    m_profile = value;
    emit profileChanged();
}

void CasClient::log(LogLevel level, const QString& message)
{
    if (m_log) m_log->log(level, message);
}

void CasClient::fail(const QString& message)
{
    setBusy(false);
    // 已通过 CAS 认证后，资料（姓名/学号）属附加信息，取不到不算登录失败：
    // 只记日志，不动登录态，也不再把红字顶到界面上。
    if (m_authenticated) {
        log(LogLevel::Warning,
            QStringLiteral("附加信息获取失败（不影响登录）：%1").arg(message));
        return;
    }
    setLastError(message);
    log(LogLevel::Warning, message);
    emit loginFinished(false, message);
}

QString CasClient::decodeBody(const QByteArray& raw, const QByteArray& contentType) const
{
    static const QRegularExpression reHdr(QStringLiteral("charset=([^\\s;]+)"),
                                          QRegularExpression::CaseInsensitiveOption);
    const auto mh = reHdr.match(QString::fromLatin1(contentType));
    const QString charset = mh.hasMatch() ? mh.captured(1).toLower().trimmed() : QString();

    if (charset == QStringLiteral("windows-1252") || charset == QStringLiteral("cp1252")) {
        QStringDecoder decoder("Windows-1252");
        return decoder(raw);
    }
    if (charset == QStringLiteral("iso-8859-1") || charset == QStringLiteral("latin1")) {
        QStringDecoder decoder("ISO-8859-1");
        return decoder(raw);
    }
    // 其余（含 GBK/GB2312/GB18030 与未声明）统一走自适应解码。
    return BodyDecoder::fromLegacy(raw);
}

int CasClient::casTimeoutMs() const
{
    // 统一认证要过外壳页 + 表单两次往返，比入网探测宽一些更稳。
    const int configured = m_cfg ? m_cfg->connectTimeoutMs() : 10000;
    return qMax(configured, 15000);
}

QUrl CasClient::casUrl(const QString& path, const QString& query) const{
    QUrl url;
    url.setScheme(constants::CAS_SCHEME);
    url.setHost(constants::CAS_HOST);
    url.setPath(path);
    if (!query.isEmpty())
        url.setQuery(query);
    return url;
}

QUrl CasClient::portalUrl(const QString& path) const
{
    QUrl url;
    url.setScheme(QStringLiteral("https"));
    url.setHost(constants::IPORTAL_HOST);
    url.setPath(path);
    return url;
}

QString CasClient::cookieValue(const QString& name) const
{
    const auto cookies = m_jar->list();
    for (const QNetworkCookie& cookie : cookies) {
        if (cookie.name().compare(name.toLatin1(), Qt::CaseInsensitive) == 0)
            return QString::fromLatin1(cookie.value());
    }
    return QString();
}

// ==================== 登录链路 / Login chain ====================

void CasClient::login(const QString& account, const QString& password)
{
    if (m_busy) return;

    // 已有 CAS 会话（TGC）时再访问登录页会被重定向去门户，拿不到登录表单。
    // 这种情况下直接改为取资料，避免"取不到 sign"的假错误。
    if (m_casSessionEstablished) {
        log(LogLevel::Info,
            QStringLiteral("已有统一认证会话，改为直接取资料 / reuse CAS session"));
        setLastError(QString());
        setBusy(true);
        fetchProfile(true);
        return;
    }

    const QString acc = account.trimmed();
    if (acc.isEmpty()) {
        fail(QStringLiteral("请输入统一身份认证账号"));
        return;
    }
    if (password.isEmpty()) {
        fail(QStringLiteral("请输入统一身份认证密码"));
        return;
    }

    // 登录页前端对账号做 toLocaleLowerCase()。
    m_account = acc.toLower();
    m_password = password;
    m_service = constants::CAS_DEFAULT_SERVICE;
    m_sign.clear();
    m_tokens.clear();
    m_stamp.clear();
    m_publicKey.clear();
    m_hops = 0;
    m_redeemedTicket = false;
    m_ticket.clear();
    m_ssoStudentId.clear();

    setProfile(QVariantMap());
    setLastError(QString());
    setBusy(true);
    log(LogLevel::Info, QStringLiteral("CAS 登录开始 / CAS login started"));
    fetchShell();
}

void CasClient::fetchShell()
{
    const QString query = QStringLiteral("service=")
        + QString::fromLatin1(QUrl::toPercentEncoding(m_service));
    const QUrl url = casUrl(constants::CAS_SHELL_PATH, query);
    m_shellUrl = url.toString();

    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
    req.setRawHeader("Accept", constants::ACCEPT_HTML.toLatin1());
    req.setRawHeader("Accept-Language", constants::ACCEPT_LANGUAGE.toLatin1());
    req.setTransferTimeout(casTimeoutMs());

    QNetworkReply* reply = m_nam->get(req);
    connect(reply, &QNetworkReply::finished, this, &CasClient::onShellReply);
}

void CasClient::onShellReply()
{
    QNetworkReply* reply = qobject_cast<QNetworkReply*>(sender());
    if (!reply) return;
    reply->deleteLater();

    if (reply->error() != QNetworkReply::NoError) {
        // 超时 / 被取消多半是当前没连上网（统一认证在公网，必须网络先通）。
        if (reply->error() == QNetworkReply::OperationCanceledError
            || reply->error() == QNetworkReply::TimeoutError) {
            fail(QStringLiteral("访问统一认证超时：请先确认本机已连上校园网。"
                                "本应用不会自动上线，网络需由系统既有连接提供。"));
        } else {
            fail(QStringLiteral("无法访问统一认证服务：%1").arg(reply->errorString()));
        }
        return;
    }

    const QString html = decodeBody(reply->readAll(),
                                    reply->header(QNetworkRequest::ContentTypeHeader).toByteArray());
    m_sign = extractSign(html);
    if (m_sign.isEmpty()) {
        fail(QStringLiteral("未能从统一认证外壳页取到 sign，登录中止"));
        return;
    }

    log(LogLevel::Debug, QStringLiteral("CAS 外壳页成功，sign 已取到 / shell page ok"));
    fetchForm();
}

void CasClient::fetchForm()
{
    const QString query = QStringLiteral("sign=") + m_sign
        + QStringLiteral("&service=") + QString::fromLatin1(QUrl::toPercentEncoding(m_service));
    const QUrl url = casUrl(constants::CAS_FORM_PATH, query);
    m_shellUrl = m_shellUrl.isEmpty() ? url.toString() : m_shellUrl;

    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
    req.setRawHeader("Accept", constants::ACCEPT_HTML.toLatin1());
    req.setRawHeader("Accept-Language", constants::ACCEPT_LANGUAGE.toLatin1());
    // 这两项缺失时服务端返回 200 空体（docs §2.2 第 2 步）。
    req.setRawHeader("X-Requested-With", "XMLHttpRequest");
    req.setRawHeader("Referer", m_shellUrl.toLatin1());
    req.setTransferTimeout(casTimeoutMs());

    QNetworkReply* reply = m_nam->get(req);
    connect(reply, &QNetworkReply::finished, this, &CasClient::onFormReply);
}

void CasClient::onFormReply()
{
    QNetworkReply* reply = qobject_cast<QNetworkReply*>(sender());
    if (!reply) return;
    reply->deleteLater();

    if (reply->error() != QNetworkReply::NoError) {
        fail(QStringLiteral("未能取到登录表单：%1").arg(reply->errorString()));
        return;
    }

    const QString html = decodeBody(reply->readAll(),
                                    reply->header(QNetworkRequest::ContentTypeHeader).toByteArray());
    m_tokens = inputValue(html, QStringLiteral("tokens"));
    m_stamp = inputValue(html, QStringLiteral("stamp"));
    m_publicKey = extractPublicKey(html);

    // 不再无条件用页面里选中 radio 的 value 覆盖 service：登录页「门户」单选给的是
    // 裸 http://iportal.gdei.edu.cn，落过去只是 SPA 首页，Shiro 不消费票据，门户
    // 会话建立不起来。仅当配置里没有 /shiro-cas 而页面提供了它时才采用。
    // Only adopt the radio value when it actually carries the Shiro callback.
    const QString checkedService = extractCheckedService(html);
    if (!m_service.contains(QStringLiteral("shiro-cas"))
        && checkedService.contains(QStringLiteral("shiro-cas")))
        m_service = checkedService;

    if (m_publicKey.isEmpty()) {
        fail(QStringLiteral("登录表单里没有找到 RSA 公钥，登录中止"));
        return;
    }
    if (m_tokens.isEmpty()) {
        fail(QStringLiteral("登录表单里没有找到 tokens 字段，登录中止"));
        return;
    }

    log(LogLevel::Debug, QStringLiteral("CAS 表单已解析，准备提交 / form parsed"));
    submitForm();
}

void CasClient::submitForm()
{
    // 口令做 RSA / PKCS#1 v1.5 加密后提交，明文不出内存。
    const std::string cipher =
        cas::encryptPkcs1v15Base64(m_publicKey.toStdString(), m_password.toStdString());
    if (cipher.empty()) {
        fail(QStringLiteral("口令加密失败，登录中止"));
        return;
    }

    QByteArray body;
    auto addField = [&body](const QString& key, const QString& value) {
        if (!body.isEmpty())
            body += '&';
        body += QUrl::toPercentEncoding(key);
        body += '=';
        body += QUrl::toPercentEncoding(value);
    };

    addField(QStringLiteral("username"), m_account);
    addField(QStringLiteral("password"), QString::fromStdString(cipher));
    addField(QStringLiteral("tokens"), m_tokens);
    addField(QStringLiteral("stamp"),
             m_stamp.isEmpty() ? QString::number(QDateTime::currentSecsSinceEpoch()) : m_stamp);
    addField(QStringLiteral("service"), m_service);
    addField(QStringLiteral("renew"), QStringLiteral("true"));

    QNetworkRequest req(casUrl(constants::CAS_SUBMIT_PATH));
    req.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
    req.setHeader(QNetworkRequest::ContentTypeHeader,
                  QStringLiteral("application/x-www-form-urlencoded"));
    req.setRawHeader("Accept", constants::ACCEPT_HTML.toLatin1());
    req.setRawHeader("Accept-Language", constants::ACCEPT_LANGUAGE.toLatin1());
    req.setRawHeader("X-Requested-With", "XMLHttpRequest");
    req.setRawHeader("Referer", m_shellUrl.toLatin1());
    req.setTransferTimeout(casTimeoutMs());

    QNetworkReply* reply = m_nam->post(req, body);
    connect(reply, &QNetworkReply::finished, this, &CasClient::onSubmitReply);
}

void CasClient::onSubmitReply()
{
    QNetworkReply* reply = qobject_cast<QNetworkReply*>(sender());
    if (!reply) return;
    reply->deleteLater();

    m_password.clear(); // 提交后立即丢弃，后续不再需要。

    const QString body = decodeBody(reply->readAll(),
                                    reply->header(QNetworkRequest::ContentTypeHeader).toByteArray());

    const QString target = redirectTarget(body);
    if (target.isEmpty()) {
        // 认证未通过：统一认证会把错误信息渲染在登录页里。
        QString detail;
        static const QRegularExpression tipRe(
            QStringLiteral("(?:<div[^>]*class=[\"'][^\"']*(?:error|tip|msg)[^\"']*[\"'][^>]*>)([^<]{2,120})"),
            QRegularExpression::CaseInsensitiveOption);
        if (const auto m = tipRe.match(body); m.hasMatch())
            detail = m.captured(1).trimmed();
        if (detail.isEmpty())
            detail = QStringLiteral("账号或密码不正确，或账号暂不可用");
        fail(QStringLiteral("统一身份认证未通过：%1").arg(detail));
        return;
    }

    // CAS 已接受账号密码：到这一步就算认证成功，先让登录通过，资料随后尽力补齐。
    // Once CAS accepts the credentials the login succeeds; profile is best-effort.
    setLastError(QString());
    setAuthenticated(true);
    log(LogLevel::Info, QStringLiteral("CAS 认证通过，跟随票据跳转 / follow ticket"));
    log(LogLevel::Debug, QStringLiteral("[POST] status=%1 loc=%2 next=%3")
                             .arg(reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt())
                             .arg(QString::fromLatin1(reply->rawHeader("Location")),
                                  masked(target)));
    follow(QUrl(target), 1);
}

void CasClient::follow(const QUrl& url, int hops)
{
    if (hops > 10) {
        fail(QStringLiteral("票据跳转次数过多，已中止"));
        return;
    }
    m_hops = hops;

    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
    req.setRawHeader("Accept", constants::ACCEPT_HTML.toLatin1());
    req.setRawHeader("Accept-Language", constants::ACCEPT_LANGUAGE.toLatin1());
    req.setTransferTimeout(casTimeoutMs());
    // http → https 的降级跟随由 body JS 驱动，这里只跟随安全重定向。
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                     QNetworkRequest::NoLessSafeRedirectPolicy);

    QNetworkReply* reply = m_nam->get(req);
    connect(reply, &QNetworkReply::finished, this, &CasClient::onFollowReply);
}

void CasClient::onFollowReply()
{
    QNetworkReply* reply = qobject_cast<QNetworkReply*>(sender());
    if (!reply) return;

    const QUrl landed = reply->url();
    const QString body = decodeBody(reply->readAll(),
                                    reply->header(QNetworkRequest::ContentTypeHeader).toByteArray());
    reply->deleteLater();

    {
        QStringList sc;
        for (const QNetworkCookie& c : m_jar->list())
            sc << QString::fromLatin1(c.name());
        log(LogLevel::Debug,
            QStringLiteral("[hop %1] %2 status=%3 loc=%4 cookies=[%5] title=%6")
                .arg(m_hops)
                .arg(masked(landed.toString()))
                .arg(reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt())
                .arg(QString::fromLatin1(reply->rawHeader("Location")),
                     sc.join(QLatin1Char('|')), pageTitle(body)));
        if (landed.host().toLower() == constants::IPORTAL_HOST.toLower()) {
            log(LogLevel::Debug,
                QStringLiteral("[iportal Set-Cookie] %1")
                    .arg(QString::fromLatin1(reply->rawHeader("Set-Cookie")).left(220)));
        }
    }

    // 落地门户且 URL 带 ticket：门户 Shiro 会话还没建立。浏览器里这一步由门户 SPA
    // 的 JS 调 /shiro-cas 兑换票据完成；客户端不跑 JS，就自己兑换一次。
    {
        const QUrlQuery landedQuery(landed);
        const QString landingTicket = landedQuery.queryItemValue(QStringLiteral("ticket"));
        if (!m_redeemedTicket && !landingTicket.isEmpty()
            && landed.host().toLower() == constants::IPORTAL_HOST.toLower()) {
            m_redeemedTicket = true;
            m_ticket = landingTicket;
            log(LogLevel::Info,
                QStringLiteral("落地携带 ticket，先做门户 SSO 兑换再取资料 / portal sso"));
            beginPortalSso();
            return;
        }
    }

    // CAS 的每一跳都把下一站写在 body 的 JS 里（docs §2.2 第 4 步）。
    // 门户 SPA 的内联脚本也可能出现 window.location.href，因此只认学校域，
    // 否则会在落地页被带偏。
    const QString next = redirectTarget(body);
    if (!next.isEmpty()) {
        QUrl nextUrl(next);
        if (nextUrl.isRelative())
            nextUrl = landed.resolved(nextUrl);
        const QString host = nextUrl.host().toLower();
        const bool trusted = nextUrl.isValid()
            && (host == constants::CAS_HOST.toLower()
                || host == constants::IPORTAL_HOST.toLower()
                || host.endsWith(QStringLiteral(".gdei.edu.cn")));
        if (trusted) {
            follow(nextUrl, m_hops + 1);
            return;
        }
        log(LogLevel::Debug,
            QStringLiteral("忽略非学校域跳转 / ignoring off-campus redirect"));
    }

    // 停在 CAS 域却找不到下一跳：打出页面片段，判断是不是表单自动提交等未识别写法。
    if (landed.host().toLower() == constants::CAS_HOST.toLower()) {
        log(LogLevel::Debug,
            QStringLiteral("仍在 CAS 域且无下一跳，片段：%1")
                .arg(QString::fromUtf8(body.left(160).toUtf8())));
    }

    // 没有可信的下一跳即视为已落在门户，开始取资料。
    if (landed.isValid() && !landed.host().isEmpty())
        m_portalBase = landed.scheme() + QStringLiteral("://") + landed.host();
    m_casSessionEstablished = true;
    log(LogLevel::Info, QStringLiteral("已落到门户(%1)，开始拉取资料 / portal reached")
                            .arg(m_portalBase));
    fetchProfile(true);
}

// ==================== 资料 / Profile ====================

void CasClient::beginPortalSso()
{
    // 门户真实链路（HAR 实证）：
    //   ① GET /auth?service=<编码后的 https://iportal.gdei.edu.cn/#/>
    //      → 302 到 CAS 的 /cas/login?service=https://iportal.gdei.edu.cn/shiro-cas，
    //        并给 @iportal 域种下 customsid 会话 Cookie。这一步不能省：缺 customsid
    //        时 /shiro-cas 会把票据判为无效并 302 回 CAS 登录页。
    //   ② 跟随该 CAS 地址（带着 TGC）→ 返回 JS：/shiro-cas?ticket=ST-…
    //   ③ GET /shiro-cas?ticket=… → 302 到 /#/，同时下发 Authorization(JWT) Cookie，
    //        JWT 的 sub 就是学号。
    //   ④ 再 POST tryLoginUserInfo，此时会话成立，返回 userId/userName。
    const QString portalHome = QStringLiteral("https://") + constants::IPORTAL_HOST + QStringLiteral("/");
    const QString authSvcEnc = QString::fromLatin1(
        QUrl::toPercentEncoding(portalHome + QStringLiteral("#/")));
    const QUrl authUrl(QStringLiteral("https://") + constants::IPORTAL_HOST
                       + QStringLiteral("/auth?service=") + authSvcEnc);
    log(LogLevel::Debug, QStringLiteral("门户 /auth 预置会话：%1 / portal auth").arg(authUrl.toString()));

    QNetworkRequest authReq(authUrl);
    authReq.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
    authReq.setRawHeader("Accept", constants::ACCEPT_HTML.toLatin1());
    authReq.setRawHeader("Accept-Language", constants::ACCEPT_LANGUAGE.toLatin1());
    authReq.setRawHeader("Referer", portalHome.toLatin1());
    authReq.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::ManualRedirectPolicy);
    authReq.setTransferTimeout(casTimeoutMs());

    QNetworkReply* ra = m_nam->get(authReq);
    connect(ra, &QNetworkReply::finished, this, [this, ra, portalHome] {
        const int st = ra->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QString loc = QString::fromLatin1(ra->rawHeader("Location"));
        ra->readAll();
        ra->deleteLater();

        QStringList cds;
        for (const QNetworkCookie& c : m_jar->list())
            cds << (QString::fromLatin1(c.name()) + QLatin1Char('@') + c.domain());
        log(LogLevel::Debug, QStringLiteral("/auth status=%1 loc=%2 cookies=%3")
                                 .arg(st).arg(loc, cds.join(QLatin1Char(','))));

        QUrl casUrl;
        if (!loc.isEmpty()) {
            casUrl = QUrl(loc);
            if (casUrl.isRelative())
                casUrl = QUrl(QStringLiteral("https://") + constants::IPORTAL_HOST + loc);
        }
        if (!casUrl.isValid() || casUrl.host().isEmpty()) {
            // 兜底：/auth 未给跳转时，按已知地址直接向 CAS 取票。
            casUrl = QUrl(QStringLiteral("https://") + constants::CAS_HOST
                          + QStringLiteral("/cas/login?service=https://")
                          + constants::IPORTAL_HOST + QStringLiteral("/shiro-cas"));
        }
        log(LogLevel::Debug, QStringLiteral("SSO 取票地址：%1 / sso cas url").arg(casUrl.toString()));

        QNetworkRequest req(casUrl);
        req.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
        req.setRawHeader("Accept", constants::ACCEPT_HTML.toLatin1());
        req.setRawHeader("Accept-Language", constants::ACCEPT_LANGUAGE.toLatin1());
        req.setRawHeader("Referer", portalHome.toLatin1());
        req.setTransferTimeout(casTimeoutMs());

        QNetworkReply* r1 = m_nam->get(req);
        connect(r1, &QNetworkReply::finished, this, [this, r1] {
            const QString body = decodeBody(r1->readAll(),
                                            r1->header(QNetworkRequest::ContentTypeHeader).toByteArray());
            r1->deleteLater();

            const QString next = redirectTarget(body);
            if (next.isEmpty()) {
                log(LogLevel::Warning,
                    QStringLiteral("门户 SSO 未拿到 shiro-cas 票据，退回直接取资料"));
                requestProfileWithTicket();
                return;
            }
            QUrl shiro(next);
            const QString shiroTicket = QUrlQuery(shiro).queryItemValue(QStringLiteral("ticket"));
            log(LogLevel::Debug, QStringLiteral("门户 SSO 票据已取到，ticket=%1")
                                     .arg(shiroTicket.left(14) + QStringLiteral("…")));

            QNetworkRequest req2(shiro);
            req2.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
            req2.setRawHeader("Accept", constants::ACCEPT_HTML.toLatin1());
            req2.setRawHeader("Referer", "https://security.gdei.edu.cn/");
            // 手动重定向：要看清 /shiro-cas 到底回 302（成功）还是 200（失败页）。
            req2.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                              QNetworkRequest::ManualRedirectPolicy);
            req2.setTransferTimeout(casTimeoutMs());

            QNetworkReply* r2 = m_nam->get(req2);
            connect(r2, &QNetworkReply::finished, this, [this, r2] {
                const int st = r2->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
                const QString loc = QString::fromLatin1(r2->rawHeader("Location"));
                const QByteArray body = r2->readAll();
                const QUrl base = r2->url();
                log(LogLevel::Debug,
                    QStringLiteral("/shiro-cas status=%1 loc=%2 bytes=%3 title=%4")
                        .arg(st).arg(loc).arg(body.size())
                        .arg(pageTitle(QString::fromUtf8(body.left(1200)))));
                r2->deleteLater();

                // 成功时 /shiro-cas 已下发 Authorization(JWT)，sub 即学号，先兜底记下。
                captureSsoIdentity();

                // 手动重定向时，302 的下一跳（/#/）要自己走一次，确保会话生效。
                if (st >= 300 && st < 400 && !loc.isEmpty()) {
                    QUrl nxt(loc);
                    if (nxt.isRelative())
                        nxt = base.resolved(nxt);
                    QNetworkRequest req3(nxt);
                    req3.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
                    req3.setRawHeader("Accept", constants::ACCEPT_HTML.toLatin1());
                    QNetworkReply* r3 = m_nam->get(req3);
                    connect(r3, &QNetworkReply::finished, this, [this, r3] {
                        r3->deleteLater();
                        requestProfileWithTicket();
                    });
                    return;
                }
                requestProfileWithTicket();
            });
        });
    });
}

void CasClient::captureSsoIdentity()
{
    // /shiro-cas 成功时下发 Authorization=<JWT> Cookie，payload.sub 即学号。
    for (const QNetworkCookie& c : m_jar->list()) {
        if (QString::fromLatin1(c.name()).compare(QStringLiteral("Authorization"),
                                                  Qt::CaseInsensitive) != 0)
            continue;
        const QList<QByteArray> parts = c.value().split('.');
        if (parts.size() < 2)
            return;
        QByteArray payload = parts.at(1);
        payload.replace('-', '+');
        payload.replace('_', '/');
        while (payload.size() % 4 != 0)
            payload.append('=');
        const QJsonDocument doc = QJsonDocument::fromJson(QByteArray::fromBase64(payload));
        if (!doc.isObject())
            return;
        const QString sub = doc.object().value(QStringLiteral("sub")).toString().trimmed();
        if (!sub.isEmpty()) {
            m_ssoStudentId = sub;
            log(LogLevel::Debug, QStringLiteral("从 Authorization JWT 取到学号：%1").arg(sub));
        }
        return;
    }
}

void CasClient::requestProfileWithTicket()
{
    // 门户前端真实调用：POST tryLoginUserInfo（空表单），鉴权靠 /shiro-cas 建立的会话，
    // 不发送 Authorization，仅带 csrf / gatewayAppId / XHR 头（HAR 实测）。
    QUrl url((m_portalBase.isEmpty() ? QStringLiteral("https://") + constants::IPORTAL_HOST
                                     : m_portalBase)
             + QStringLiteral("/tryLoginUserInfo"));

    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
    req.setHeader(QNetworkRequest::ContentTypeHeader,
                  QStringLiteral("application/x-www-form-urlencoded;charset=utf-8"));
    req.setRawHeader("Accept", constants::ACCEPT_AJAX.toLatin1());
    req.setRawHeader("Accept-Language", constants::ACCEPT_LANGUAGE.toLatin1());
    req.setRawHeader("X-Requested-With", "XMLHttpRequest");
    req.setRawHeader("gatewayAppId", constants::IPORTAL_GATEWAY_APP_ID.toLatin1());
    req.setRawHeader("Origin", "https://iportal.gdei.edu.cn");
    req.setRawHeader("Referer", "https://iportal.gdei.edu.cn/");

    const qint64 ts = QDateTime::currentMSecsSinceEpoch();
    const QByteArray csrf = QCryptographicHash::hash(
        (QStringLiteral("timestamp=") + QString::number(ts)
         + QStringLiteral(",key=") + constants::IPORTAL_GATEWAY_KEY).toUtf8(),
        QCryptographicHash::Md5).toHex();
    req.setRawHeader("csrfTimestamp", QByteArray::number(ts));
    req.setRawHeader("csrfToken", csrf);
    req.setTransferTimeout(casTimeoutMs());

    QNetworkReply* reply = m_nam->post(req, QByteArray());
    connect(reply, &QNetworkReply::finished, this, &CasClient::onTicketProfileReply);
}

void CasClient::onTicketProfileReply()
{
    QNetworkReply* reply = qobject_cast<QNetworkReply*>(sender());
    if (!reply) return;
    const QByteArray raw = reply->readAll();
    const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const QString ctype = reply->header(QNetworkRequest::ContentTypeHeader).toString();
    reply->deleteLater();

    log(LogLevel::Debug,
        QStringLiteral("[tryLoginUserInfo] status=%1 ctype=%2 bytes=%3")
            .arg(status).arg(ctype).arg(raw.size()));

    QJsonDocument doc = QJsonDocument::fromJson(raw);
    QJsonObject root = doc.isObject() ? doc.object() : QJsonObject();
    if (root.value(QStringLiteral("data")).isObject())
        root = root.value(QStringLiteral("data")).toObject();

    const QString name = root.value(QStringLiteral("userName")).toString().trimmed();
    QString studentId = root.value(QStringLiteral("userId")).toString().trimmed();
    if (studentId.isEmpty())
        studentId = m_ssoStudentId; // JWT(sub) 兜底
    if (name.isEmpty() && studentId.isEmpty()) {
        log(LogLevel::Warning,
            QStringLiteral("tryLoginUserInfo 未返回姓名/学号（HTTP %1）：%2")
                .arg(status).arg(QString::fromUtf8(raw.left(180))));
        fetchProfile(true); // 退回多路径尽力尝试
        return;
    }

    QVariantMap profile;
    profile.insert(QStringLiteral("name"), name);
    profile.insert(QStringLiteral("studentId"), studentId);
    profile.insert(QStringLiteral("account"), m_account);
    profile.insert(QStringLiteral("className"),
                   root.value(QStringLiteral("departmentName")).toString().trimmed());
    profile.insert(QStringLiteral("userType"),
                   root.value(QStringLiteral("userType")).toString().trimmed());
    profile.insert(QStringLiteral("sex"),
                   root.value(QStringLiteral("sex")).toString().trimmed());
    profile.insert(QStringLiteral("avatar"),
                   root.value(QStringLiteral("headPortrait")).toString().trimmed());

    setProfile(profile);
    setAuthenticated(true);
    setBusy(false);
    setLastError(QString());
    log(LogLevel::Info, QStringLiteral("统一身份认证资料已获取 / CAS profile loaded"));
}

void CasClient::fetchProfile(bool /*viaPost*/)
{
    // 文档只给了资料接口名（tryLoginUserInfo），未给前缀；按常见前缀逐个试探。
    // 鉴权不通过时后端会返回 index.html（HTTP 200 但内容是 HTML），据此换下一个。
    m_profilePaths = {
        QStringLiteral("/tryLoginUserInfo"),
        QStringLiteral("/api/authc/tryLoginUserInfo"),
        QStringLiteral("/upp/tryLoginUserInfo"),
        QStringLiteral("/api/upp/tryLoginUserInfo"),
        QStringLiteral("/api/upp/userControl/getLoginInfo"),
        QStringLiteral("/upp/userControl/getLoginInfo"),
    };
    m_profileIndex = 0;

    // 记录门户下发的 Cookie 名称（不打值），用于判断 Authorization 令牌是否已到位。
    QStringList names;
    for (const QNetworkCookie& c : m_jar->list())
        names << (QString::fromLatin1(c.name()) + QLatin1Char('@') + c.domain());
    log(LogLevel::Debug, QStringLiteral("门户 Cookie：%1 / portal cookies").arg(names.join(',')));

    requestNextProfile();
}

void CasClient::requestNextProfile()
{
    if (m_profileIndex >= m_profilePaths.size()) {
        fail(QStringLiteral("已通过统一身份认证，但取不到门户资料（姓名/学号）。"
                            "可能缺少门户授权令牌，详情见日志。"));
        return;
    }
    const QString path = m_profilePaths.at(m_profileIndex);

    QUrl url = m_portalBase.isEmpty() ? portalUrl(path) : QUrl(m_portalBase + path);

    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader, constants::USER_AGENT);
    req.setHeader(QNetworkRequest::ContentTypeHeader,
                  QStringLiteral("application/x-www-form-urlencoded"));
    req.setRawHeader("Accept", constants::ACCEPT_AJAX.toLatin1());
    req.setRawHeader("Accept-Language", constants::ACCEPT_LANGUAGE.toLatin1());
    req.setRawHeader("X-Requested-With", "XMLHttpRequest");
    req.setRawHeader("gatewayAppId", constants::IPORTAL_GATEWAY_APP_ID.toLatin1());
    // 门户把内部令牌放在 JS 可见的 Authorization cookie 里（docs §3）。
    const QString token = cookieValue(QStringLiteral("Authorization"));
    if (!token.isEmpty())
        req.setRawHeader("Authorization", token.toLatin1());
    req.setTransferTimeout(casTimeoutMs());

    QNetworkReply* reply = m_nam->post(req, QByteArray());
    reply->setProperty("path", path);
    connect(reply, &QNetworkReply::finished, this, &CasClient::onProfileReply);
}

void CasClient::onProfileReply()
{
    QNetworkReply* reply = qobject_cast<QNetworkReply*>(sender());
    if (!reply) return;
    reply->deleteLater();

    const QString path = reply->property("path").toString();
    const QByteArray raw = reply->readAll();
    const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const QString ctype = reply->header(QNetworkRequest::ContentTypeHeader).toString();
    const QByteArray head = raw.left(64).trimmed().toLower();

    log(LogLevel::Debug,
        QStringLiteral("[profile] %1 status=%2 ctype=%3 loc=%4 bytes=%5 title=%6")
            .arg(path).arg(status).arg(ctype)
            .arg(QString::fromLatin1(reply->rawHeader("Location")))
            .arg(raw.size())
            .arg(pageTitle(QString::fromUtf8(raw.left(600)))));

    // SPA 兜底：鉴权不通过时后端回 index.html —— HTTP 200 但内容是 HTML。
    const bool looksHtml = head.startsWith("<!doctype") || head.startsWith("<html")
        || (ctype.contains(QStringLiteral("html"), Qt::CaseInsensitive)
            && !raw.trimmed().startsWith('{'));

    if (looksHtml) {
        log(LogLevel::Debug,
            QStringLiteral("资料路径 %1 返回 HTML 兜底（鉴权未通过），换下一个 / next").arg(path));
        ++m_profileIndex;
        requestNextProfile();
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(raw);
    if (doc.isNull() || !doc.isObject()) {
        log(LogLevel::Debug, QStringLiteral("资料路径 %1 非 JSON（HTTP %2），换下一个 / next")
                                 .arg(path).arg(status));
        ++m_profileIndex;
        requestNextProfile();
        return;
    }

    QJsonObject root = doc.object();
    // 统一包一层 data 的形态更常见；两种都兼容。
    if (root.value(QStringLiteral("data")).isObject())
        root = root.value(QStringLiteral("data")).toObject();

    // 只取展示所需字段，高敏感项（身份证/手机/考生号等）一律不读（docs §6）。
    const QString name = root.value(QStringLiteral("userName")).toString().trimmed();
    const QString studentId = root.value(QStringLiteral("userId")).toString().trimmed();
    if (name.isEmpty() && studentId.isEmpty()) {
        // 打出响应尾部结构，便于判断是"未登录"还是字段名不同（不含姓名学号时才打）。
        log(LogLevel::Debug,
            QStringLiteral("资料路径 %1 有 JSON 但缺姓名/学号，换下一个 / next：%2")
                .arg(path, QString::fromUtf8(raw.left(180))));
        ++m_profileIndex;
        requestNextProfile();
        return;
    }

    QVariantMap profile;
    profile.insert(QStringLiteral("name"), name);              // 姓名
    profile.insert(QStringLiteral("studentId"), studentId);    // 学号
    profile.insert(QStringLiteral("account"), m_account);      // 统一身份认证账号
    profile.insert(QStringLiteral("className"),
                   root.value(QStringLiteral("departmentName")).toString().trimmed());
    profile.insert(QStringLiteral("userType"),
                   root.value(QStringLiteral("userType")).toString().trimmed());
    profile.insert(QStringLiteral("sex"),
                   root.value(QStringLiteral("sex")).toString().trimmed());
    profile.insert(QStringLiteral("avatar"),
                   root.value(QStringLiteral("headPortrait")).toString().trimmed());

    setProfile(profile);
    setAuthenticated(true);
    setBusy(false);
    setLastError(QString());
    log(LogLevel::Info, QStringLiteral("统一身份认证资料已获取（%1）/ CAS profile loaded").arg(path));
}

void CasClient::refreshProfile()
{
    if (m_busy) return;
    if (!m_authenticated && !m_casSessionEstablished) {
        fail(QStringLiteral("尚未登录统一身份认证"));
        return;
    }
    setBusy(true);
    setLastError(QString());
    fetchProfile(true);
}

void CasClient::clearSession()
{
    setAuthenticated(false);
    setProfile(QVariantMap());
    setBusy(false);
    setLastError(QString());
    m_account.clear();
    m_password.clear();
    m_sign.clear();
    m_tokens.clear();
    m_stamp.clear();
    m_publicKey.clear();
    m_hops = 0;
    m_portalBase.clear();
    m_casSessionEstablished = false;
    m_redeemedTicket = false;
    m_ticket.clear();
    m_ssoStudentId.clear();
    m_profilePaths.clear();
    m_profileIndex = 0;

    // 换全新 Jar 丢弃 CAS / 门户 Cookie。
    // 注意：setCookieJar 会接管并删除旧 Jar（QNAM 拥有它），此处不能再碰旧指针。
    m_jar = new SessionCookieJar(this);
    m_nam->setCookieJar(m_jar);

    log(LogLevel::Info, QStringLiteral("CAS 会话已清空 / CAS session cleared"));
}

} // namespace gdei
