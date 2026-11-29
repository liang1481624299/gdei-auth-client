// src/net/ServiceProbe.hpp
// 端口与服务探测：对已发现的主机做一次小范围 TCP 连接探测，并抓取 HTTP/TLS 特征。
// Service fingerprinting: small fixed TCP port probe plus HTTP/TLS banners.
//
// 边界 / Scope notes:
//   * 只探测发现结果里已存在的主机，不做网段扫描、ARP 风暴或全网广播 / Only probes
//     already-known hosts; no subnet sweep, ARP storm or whole-network broadcast.
//   * 端口表固定且很小，不做全端口扫描 / Fixed tiny port list, never a full scan.
//   * 同一时刻只跑一台主机，其余排队；单台主机受总时长预算约束，主机内端口并发但整体限速。
//     One host at a time, queued; per-host time budget caps the whole burst.
//   * TLS 指纹仅读取证书 CN/Organization 做设备识别，绝不携带或回传任何凭证，
//     VerifyNone 模式禁止复用到门户/认证链路。/ TLS VerifyNone reads CN/Org for
//     fingerprinting only; no credentials are sent, and this mode must never back auth flows.
#ifndef GDEI_SERVICE_PROBE_HPP
#define GDEI_SERVICE_PROBE_HPP

#include <QByteArray>
#include <QList>
#include <QObject>
#include <QString>
#include <QStringList>

QT_BEGIN_NAMESPACE
class QTcpSocket;
class QSslSocket;
class QTimer;
QT_END_NAMESPACE

namespace gdei {

struct ServiceHit {
    quint16 port = 0;
    QString service; // http / https / smb / rdp / ssh ...
    QString banner;  // HTTP Server 头或 TLS 证书 CN / Server header or certificate CN.
    QString detail;  // 其它细节，如 HTTP 状态行 / Extra detail such as the HTTP status line.
    QString title;   // HTTP 页面 <title>（常用于自带设备名）/ HTML title, often the device name.
};

class ServiceProbe : public QObject {
    Q_OBJECT
public:
    explicit ServiceProbe(QObject* parent = nullptr);
    ~ServiceProbe() override;

    void probe(const QString& ip);
    bool isBusy() const { return !m_currentIp.isEmpty(); }
    void cancelAll();

    static QStringList probePorts();
    static QString serviceNameForPort(quint16 port);
    static bool isWebPort(quint16 port);
    static bool isTlsPort(quint16 port);

signals:
    void finished(const QString& ip, const QList<gdei::ServiceHit>& hits);

private:
    struct PlainAttempt {
        QTcpSocket* socket = nullptr;
        quint16 port = 0;
        bool hit = false;
        bool bannerAsked = false;
        QByteArray buffer;
    };

    struct TlsAttempt {
        QSslSocket* socket = nullptr;
        quint16 port = 0;
    };

    void startNext();
    void finishCurrent();
    void onPlainConnected(PlainAttempt* attempt);
    void onPlainReadyRead(PlainAttempt* attempt);

    QStringList m_queue;
    QString m_currentIp;
    QList<PlainAttempt*> m_plain;
    QList<TlsAttempt*> m_tls;
    QList<ServiceHit> m_hits;
    QTimer* m_deadline = nullptr;
};

} // namespace gdei

#endif // GDEI_SERVICE_PROBE_HPP
