// src/net/ServiceProbe.cpp
// 端口与服务探测实现 / service fingerprinting implementation.
#include "net/ServiceProbe.hpp"

#include <QSslCertificate>
#include <QSslSocket>
#include <QTcpSocket>
#include <QTimer>

namespace gdei {
namespace {

// 固定小端口表 / fixed, tiny port list.
const QList<quint16>& ports() {
    static const QList<quint16> list = {
        80, 443, 445, 139, 22, 3389, 8080, 8443, 21, 23, 53, 5900, 9100,
        3000, 5244, 8000, 8888, 47821
    };
    return list;
}

// 单台主机总预算 / total budget per host.
constexpr int kHostBudgetMs = 1600;

QString serverHeaderOf(const QByteArray& buffer) {
    const QStringList lines =
        QString::fromUtf8(buffer).split(QStringLiteral("\r\n"), Qt::SkipEmptyParts);
    for (const QString& line : lines) {
        if (line.toLower().startsWith(QStringLiteral("server:")))
            return line.mid(7).trimmed().left(80);
    }
    return {};
}

QString statusLineOf(const QByteArray& buffer) {
    const int end = buffer.indexOf("\r\n");
    if (end <= 0)
        return {};
    return QString::fromUtf8(buffer.left(end)).trimmed().left(64);
}

QString titleOf(const QByteArray& buffer) {
    // 抓 HTML 的 <title>，嵌入式面板常把型号写在标题里。
    // Grab the HTML <title>; embedded panels usually put the model there.
    const QString text = QString::fromUtf8(buffer);
    const int open = text.indexOf(QStringLiteral("<title"), 0, Qt::CaseInsensitive);
    if (open < 0)
        return {};
    const int gt = text.indexOf(QLatin1Char('>'), open);
    if (gt < 0)
        return {};
    const int close = text.indexOf(QStringLiteral("</title>"), gt, Qt::CaseInsensitive);
    if (close < 0)
        return {};
    return text.mid(gt + 1, close - gt - 1).simplified().left(64);
}

} // namespace

QStringList ServiceProbe::probePorts() {
    QStringList out;
    for (quint16 port : ports())
        out << QString::number(port);
    return out;
}

bool ServiceProbe::isWebPort(quint16 port) {
    return port == 80 || port == 8080 || port == 5000 || port == 8000 || port == 8081
        || port == 3000 || port == 5244 || port == 8888;
}

bool ServiceProbe::isTlsPort(quint16 port) {
    return port == 443 || port == 8443;
}

QString ServiceProbe::serviceNameForPort(quint16 port) {
    switch (port) {
    case 21:
        return QStringLiteral("ftp");
    case 22:
        return QStringLiteral("ssh");
    case 23:
        return QStringLiteral("telnet");
    case 53:
        return QStringLiteral("dns");
    case 80:
        return QStringLiteral("http");
    case 139:
        return QStringLiteral("netbios");
    case 443:
        return QStringLiteral("https");
    case 445:
        return QStringLiteral("smb");
    case 3389:
        return QStringLiteral("rdp");
    case 5900:
        return QStringLiteral("vnc");
    case 8080:
        return QStringLiteral("http-alt");
    case 8443:
        return QStringLiteral("https-alt");
    case 9100:
        return QStringLiteral("printer");
    case 3000:
    case 8000:
    case 8888:
        return QStringLiteral("http-alt");
    case 5244:
        return QStringLiteral("openlist");
    case 47821:
        return QStringLiteral("gdei-xfer");
    default:
        return QStringLiteral("tcp");
    }
}

ServiceProbe::ServiceProbe(QObject* parent) : QObject(parent) {
    m_deadline = new QTimer(this);
    m_deadline->setSingleShot(true);
    connect(m_deadline, &QTimer::timeout, this, &ServiceProbe::finishCurrent);
}

ServiceProbe::~ServiceProbe() {
    cancelAll();
}

void ServiceProbe::cancelAll() {
    m_queue.clear();
    m_deadline->stop();
    for (PlainAttempt* attempt : m_plain) {
        if (attempt->socket) {
            attempt->socket->abort();
            attempt->socket->deleteLater();
        }
        delete attempt;
    }
    m_plain.clear();
    for (TlsAttempt* attempt : m_tls) {
        if (attempt->socket) {
            attempt->socket->abort();
            attempt->socket->deleteLater();
        }
        delete attempt;
    }
    m_tls.clear();
    m_hits.clear();
    m_currentIp.clear();
}

void ServiceProbe::probe(const QString& ip) {
    if (ip.isEmpty())
        return;
    if (m_currentIp == ip || m_queue.contains(ip))
        return;
    m_queue.append(ip);
    if (!isBusy())
        startNext();
}

void ServiceProbe::startNext() {
    if (!m_queue.isEmpty()) {
        m_currentIp = m_queue.takeFirst();
        m_hits.clear();

        for (quint16 port : ports()) {
            if (isTlsPort(port)) {
                TlsAttempt* attempt = new TlsAttempt;
                attempt->port = port;
                QSslSocket* sock = new QSslSocket(this);
                attempt->socket = sock;
                // 忽略证书错误：仅为读取 CN/Organization 做设备指纹，不做身份校验；
                // 此 socket 不发送任何账号/口令/Cookie，禁止复用到认证链路。
                // Ignore errors: read CN/Org for fingerprinting only, no identity check;
                // no credentials/Cookies are sent here, and this must not back auth flows.
                sock->setPeerVerifyMode(QSslSocket::VerifyNone);
                QObject::connect(sock, &QSslSocket::connected, this, [this, attempt] {
                    ServiceHit hit;
                    hit.port = attempt->port;
                    hit.service = serviceNameForPort(attempt->port);
                    m_hits.append(hit);
                });
                QObject::connect(sock, &QSslSocket::encrypted, this, [this, attempt] {
                    // 证书要等握手完成才拿得到 / Certificate is only available after handshake.
                    const QSslCertificate cert = attempt->socket->peerCertificate();
                    if (!cert.isNull()) {
                        const QString cn = cert.subjectInfo(QSslCertificate::CommonName).value(0);
                        const QString org = cert.subjectInfo(QSslCertificate::Organization).value(0);
                        for (ServiceHit& hit : m_hits) {
                            if (hit.port != attempt->port)
                                continue;
                            if (!cn.isEmpty())
                                hit.banner = cn.left(80);
                            if (!org.isEmpty())
                                hit.detail = org.left(64);
                            break;
                        }
                    }
                    attempt->socket->disconnectFromHost();
                });
                sock->connectToHostEncrypted(m_currentIp, port);
                m_tls.append(attempt);
                continue;
            }

            PlainAttempt* attempt = new PlainAttempt;
            attempt->port = port;
            QTcpSocket* sock = new QTcpSocket(this);
            attempt->socket = sock;
            QObject::connect(sock, &QTcpSocket::connected, this,
                             [this, attempt] { onPlainConnected(attempt); });
            QObject::connect(sock, &QTcpSocket::readyRead, this,
                             [this, attempt] { onPlainReadyRead(attempt); });
            sock->connectToHost(m_currentIp, port);
            m_plain.append(attempt);
        }

        m_deadline->start(kHostBudgetMs);
        return;
    }
}

void ServiceProbe::onPlainConnected(PlainAttempt* attempt) {
    if (!attempt || attempt->hit)
        return;
    attempt->hit = true;

    ServiceHit hit;
    hit.port = attempt->port;
    hit.service = serviceNameForPort(attempt->port);
    m_hits.append(hit);

    if (isWebPort(attempt->port)) {
        attempt->bannerAsked = true;
        // 用 GET 而不是 HEAD：不少嵌入式 Web 面板对 HEAD 直接 405/直接断开。
        // Use GET instead of HEAD: many embedded panels reject or drop HEAD.
        attempt->socket->write(QByteArray("GET / HTTP/1.0\r\nHost: ")
                               + m_currentIp.toUtf8()
                               + QByteArray("\r\nUser-Agent: GDEI-Discovery/1.0\r\n"
                                            "Accept: text/html,*/*\r\n"
                                            "Connection: close\r\n\r\n"));
    } else if (attempt->port == 22 || attempt->port == 21 || attempt->port == 23) {
        // SSH/FTP/Telnet 是「服务端先说」：连上后啥也不发，直接等 banner。
        // SSH/FTP/Telnet speak first: send nothing and wait for the banner.
        attempt->bannerAsked = true;
    }
}

void ServiceProbe::onPlainReadyRead(PlainAttempt* attempt) {
    if (!attempt || !attempt->bannerAsked)
        return;
    attempt->buffer.append(attempt->socket->readAll());
    if (attempt->buffer.size() > 4096)
        attempt->socket->abort();
}

void ServiceProbe::finishCurrent() {
    if (m_currentIp.isEmpty())
        return;

    // 收尾：合并 HTTP 抓包结果，再清理 socket。
    // Wrap up: fold banner results into the hit list, then tear down sockets.
    for (PlainAttempt* attempt : m_plain) {
        if (!attempt->hit)
            continue;
        const QString server = serverHeaderOf(attempt->buffer);
        const QString status = statusLineOf(attempt->buffer);
        const QString title = titleOf(attempt->buffer);
        QString rawBanner;
        if (attempt->port == 22 || attempt->port == 21 || attempt->port == 23) {
            // 取第一行原始横幅 / First raw banner line.
            const QString text = QString::fromUtf8(attempt->buffer);
            const int nl = text.indexOf(QLatin1Char('\n'));
            rawBanner = (nl < 0 ? text : text.left(nl)).simplified().left(96);
        }
        for (ServiceHit& hit : m_hits) {
            if (hit.port != attempt->port)
                continue;
            if (!server.isEmpty())
                hit.banner = server;
            if (!rawBanner.isEmpty() && hit.banner.isEmpty())
                hit.banner = rawBanner;
            if (!status.isEmpty() && hit.detail.isEmpty() && isWebPort(attempt->port))
                hit.detail = status;
            if (!title.isEmpty())
                hit.title = title;
            break;
        }
        if (attempt->socket) {
            attempt->socket->abort();
            attempt->socket->deleteLater();
        }
        delete attempt;
    }
    m_plain.clear();

    for (TlsAttempt* attempt : m_tls) {
        if (attempt->socket) {
            attempt->socket->abort();
            attempt->socket->deleteLater();
        }
        delete attempt;
    }
    m_tls.clear();

    const QString ip = m_currentIp;
    QList<ServiceHit> hits = m_hits;
    m_hits.clear();
    m_currentIp.clear();

    emit finished(ip, hits);
    startNext();
}

} // namespace gdei
