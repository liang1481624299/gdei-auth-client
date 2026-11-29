// src/net/SsdpProbe.hpp
// SSDP/UPnP 探测：拿到设备自报的型号、系统头与服务描述。
// SSDP/UPnP discovery: device-advertised model, OS-ish SERVER header and description.
// 用途 / Why: 路由器、NAS、电视、打印机通常在 UPnP 描述里直接写清「型号 + 厂商」，
// 这是内网里最省事又最准确的一类补充信息。
#ifndef GDEI_SSDP_PROBE_HPP
#define GDEI_SSDP_PROBE_HPP

#include <QList>
#include <QObject>
#include <QSet>
#include <QString>

QT_BEGIN_NAMESPACE
class QUdpSocket;
class QNetworkAccessManager;
class QNetworkReply;
class QTimer;
QT_END_NAMESPACE

namespace gdei {

class SsdpProbe : public QObject {
    Q_OBJECT
public:
    explicit SsdpProbe(QObject* parent = nullptr);

    // 发起一次 M-SEARCH 并收集应答（默认 3 秒窗口）。
    // Fire one M-SEARCH and collect answers for a short window.
    void discover();
    void stop();

signals:
    // 收到一条 SSDP 应答 / One SSDP response received.
    void found(const QString& ip, const QString& server, const QString& location,
               const QString& deviceType, const QString& usn);
    // 描述 XML 解析结果 / Parsed device description.
    void described(const QString& ip, const QString& friendlyName, const QString& modelName,
                   const QString& manufacturer, const QString& modelNumber);

private:
    void sendSearch();
    void readFrom(QUdpSocket* socket);
    void onReadyRead();
    void requestDescription(const QString& ip, const QString& location);
    void onDescriptionFinished(QNetworkReply* reply, const QString& ip);

    QUdpSocket* m_socket = nullptr;
    QList<QUdpSocket*> m_extra; // 每个网卡地址一个临时 socket / one temporary socket per interface
    QNetworkAccessManager* m_http = nullptr;
    QTimer* m_window = nullptr;
    QSet<QString> m_seenLocations;
};

} // namespace gdei

#endif // GDEI_SSDP_PROBE_HPP
