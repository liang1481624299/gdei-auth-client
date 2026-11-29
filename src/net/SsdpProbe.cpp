// src/net/SsdpProbe.cpp
// SSDP 探测实现 / SSDP probing implementation.
#include "net/SsdpProbe.hpp"

#include <QNetworkAccessManager>
#include <QNetworkDatagram>
#include <QNetworkInterface>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QTimer>
#include <QUdpSocket>
#include <QUrl>
#include <QXmlStreamReader>

namespace gdei {
namespace {

const QString kSsdpAddress = QStringLiteral("239.255.255.250");
constexpr quint16 kSsdpPort = 1900;
constexpr int kCollectMs = 3000;
constexpr int kDescribeTimeoutMs = 2500;
constexpr qint64 kMaxDescriptionBytes = 48 * 1024;

QString headerValue(const QString& payload, const QString& header) {
    const QStringList lines = payload.split(QStringLiteral("\r\n"));
    for (const QString& line : lines) {
        const int colon = line.indexOf(QLatin1Char(':'));
        if (colon <= 0)
            continue;
        if (line.left(colon).trimmed().compare(header, Qt::CaseInsensitive) == 0)
            return line.mid(colon + 1).trimmed();
    }
    return {};
}

} // namespace

SsdpProbe::SsdpProbe(QObject* parent) : QObject(parent) {
    m_http = new QNetworkAccessManager(this);

    m_window = new QTimer(this);
    m_window->setSingleShot(true);
    m_window->setInterval(kCollectMs);
    QObject::connect(m_window, &QTimer::timeout, this, &SsdpProbe::stop);
}

void SsdpProbe::discover() {
    m_seenLocations.clear();
    sendSearch();
    // 重复发两轮，降低组播丢包概率 / resend twice to survive multicast loss.
    QTimer::singleShot(600, this, [this] {
        if (m_window->isActive())
            sendSearch();
    });
    QTimer::singleShot(1300, this, [this] {
        if (m_window->isActive())
            sendSearch();
    });
    if (!m_window->isActive())
        m_window->start();
}

void SsdpProbe::sendSearch() {
    const QByteArray request =
        "M-SEARCH * HTTP/1.1\r\n"
        "HOST: 239.255.255.250:1900\r\n"
        "MAN: \"ssdp:discover\"\r\n"
        "MX: 2\r\n"
        "ST: ssdp:all\r\n"
        "USER-AGENT: Windows/10.0 UPnP/1.1 GDEI-Discovery/1.0\r\n"
        "\r\n";

    // 隧道/虚拟网卡一律不参与发现，符合「VPN 彻底隔离」边界。
    // Tunnel/virtual interfaces never take part in discovery.
    static const QStringList blocked = {
        QStringLiteral("tailscale"), QStringLiteral("wireguard"), QStringLiteral("openvpn"),
        QStringLiteral("zerotier"), QStringLiteral("vpn"), QStringLiteral("tun"),
        QStringLiteral("tap"), QStringLiteral("ppp"), QStringLiteral("docker"),
        QStringLiteral("vethernet"), QStringLiteral("vmware"), QStringLiteral("virtualbox"),
        QStringLiteral("hyper-v"), QStringLiteral("loopback"), QStringLiteral("npcap")
    };

    // 逐网卡发送：多网卡机器上一次 writeDatagram 只会走默认路由，容易漏掉对端。
    // Send per interface: on multi-homed hosts a single send only uses the default route.
    bool sent = false;
    const QList<QNetworkInterface> interfaces = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface& iface : interfaces) {
        const auto flags = iface.flags();
        if (!(flags & QNetworkInterface::IsUp) || !(flags & QNetworkInterface::IsRunning)
            || (flags & QNetworkInterface::IsLoopBack))
            continue;
        const QString name = iface.humanReadableName().toLower()
                             + QLatin1Char(' ') + iface.name().toLower();
        bool skip = false;
        for (const QString& token : blocked) {
            if (name.contains(token)) {
                skip = true;
                break;
            }
        }
        if (skip)
            continue;

        for (const QNetworkAddressEntry& entry : iface.addressEntries()) {
            if (entry.ip().protocol() != QAbstractSocket::IPv4Protocol || entry.ip().isLoopback())
                continue;
            QUdpSocket* sock = new QUdpSocket(this);
            if (!sock->bind(entry.ip(), 0)) {
                sock->deleteLater();
                continue;
            }
            sock->setMulticastInterface(iface);
            sock->writeDatagram(request, QHostAddress(kSsdpAddress), kSsdpPort);
            QObject::connect(sock, &QUdpSocket::readyRead, this,
                             [this, sock] { readFrom(sock); });
            m_extra.append(sock);
            sent = true;
        }
    }

    if (m_extra.size() > 32) {
        // 防御：异常网卡爆炸时丢掉最早的临时 socket / Guard against runaway sockets.
        while (m_extra.size() > 16) {
            QUdpSocket* old = m_extra.takeFirst();
            old->close();
            old->deleteLater();
        }
    }

    if (!sent) {
        if (!m_socket) {
            m_socket = new QUdpSocket(this);
            m_socket->bind(QHostAddress::AnyIPv4, 0);
            QObject::connect(m_socket, &QUdpSocket::readyRead, this, &SsdpProbe::onReadyRead);
        }
        m_socket->writeDatagram(request, QHostAddress(kSsdpAddress), kSsdpPort);
    }
}

void SsdpProbe::stop() {
    m_window->stop();
    if (m_socket) {
        m_socket->close();
        m_socket->deleteLater();
    }
    m_socket = nullptr;
    for (QUdpSocket* sock : m_extra) {
        sock->close();
        sock->deleteLater();
    }
    m_extra.clear();
}

void SsdpProbe::onReadyRead() {
    readFrom(m_socket);
}

void SsdpProbe::readFrom(QUdpSocket* socket) {
    if (!socket)
        return;
    while (socket->hasPendingDatagrams()) {
        QNetworkDatagram datagram = socket->receiveDatagram();
        const QString payload = QString::fromUtf8(datagram.data());
        if (!payload.startsWith(QStringLiteral("HTTP/1.1 200"), Qt::CaseInsensitive)
            && !payload.contains(QStringLiteral("200 OK"), Qt::CaseInsensitive))
            continue;

        const QString ip = datagram.senderAddress().toString();
        if (ip.isEmpty())
            continue;
        const QString server = headerValue(payload, QStringLiteral("SERVER"));
        const QString location = headerValue(payload, QStringLiteral("LOCATION"));
        const QString st = headerValue(payload, QStringLiteral("ST"));
        const QString usn = headerValue(payload, QStringLiteral("USN"));

        emit found(ip, server, location, st, usn);
        if (!location.isEmpty())
            requestDescription(ip, location);
    }
}

void SsdpProbe::requestDescription(const QString& ip, const QString& location) {
    if (m_seenLocations.contains(location) || !m_http)
        return;
    m_seenLocations.insert(location);

    QUrl url(location);
    if (!url.isValid() || url.scheme().compare(QStringLiteral("http"), Qt::CaseInsensitive) != 0)
        return; // 只取明文描述，避免 HTTPS 证书校验开销 / Plain HTTP only.

    QNetworkRequest request(url);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::NoLessSafeRedirectPolicy);
    QNetworkReply* reply = m_http->get(request);
    QTimer::singleShot(kDescribeTimeoutMs, reply, &QNetworkReply::abort);
    QObject::connect(reply, &QNetworkReply::finished, this,
                     [this, reply, ip] { onDescriptionFinished(reply, ip); });
}

void SsdpProbe::onDescriptionFinished(QNetworkReply* reply, const QString& ip) {
    reply->deleteLater();
    if (reply->error() != QNetworkReply::NoError)
        return;

    const QByteArray body = reply->readAll();
    if (body.size() > kMaxDescriptionBytes)
        return;

    QString friendlyName;
    QString modelName;
    QString manufacturer;
    QString modelNumber;

    QXmlStreamReader reader(body);
    while (!reader.atEnd()) {
        if (reader.readNext() != QXmlStreamReader::StartElement) {
            continue;
        }
        const QString name = reader.name().toString();
        if (name != QStringLiteral("friendlyName") && name != QStringLiteral("modelName")
            && name != QStringLiteral("manufacturer")
            && name != QStringLiteral("modelNumber")) {
            continue;
        }
        const QString value = reader.readElementText().trimmed().left(80);
        if (value.isEmpty())
            continue;
        if (name == QStringLiteral("friendlyName"))
            friendlyName = value;
        else if (name == QStringLiteral("modelName"))
            modelName = value;
        else if (name == QStringLiteral("manufacturer"))
            manufacturer = value;
        else
            modelNumber = value;
    }
    if (reader.hasError() && friendlyName.isEmpty() && modelName.isEmpty())
        return;

    emit described(ip, friendlyName, modelName, manufacturer, modelNumber);
}

} // namespace gdei
