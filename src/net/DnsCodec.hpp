// src/net/DnsCodec.hpp
// 极简 DNS 报文编解码 / Minimal DNS message encoder-decoder.
// 同时服务于两条通道 / Two consumers:
//   1) mDNS(5353) 组播发现与名称采集 / multicast discovery and name harvesting
//   2) Portal 前仅放行 UDP53 时的 DNS 形状探测包 / DNS-shaped probes over UDP 53
// 只实现需要的记录类型 / Only the record types we need: A / AAAA / PTR / SRV / TXT / ANY.
#ifndef GDEI_DNS_CODEC_HPP
#define GDEI_DNS_CODEC_HPP

#include <QByteArray>
#include <QHostAddress>
#include <QList>
#include <QString>
#include <QStringList>

namespace gdei {
namespace dns {

constexpr quint16 TypeA = 1;
constexpr quint16 TypePTR = 12;
constexpr quint16 TypeTXT = 16;
constexpr quint16 TypeAAAA = 28;
constexpr quint16 TypeSRV = 33;
constexpr quint16 TypeANY = 255;

constexpr quint16 ClassIN = 1;
constexpr quint16 ClassINUnicast = 0x8001; // mDNS QU 位 / unicast-response bit

constexpr quint16 FlagResponse = 0x8000;
constexpr quint16 FlagAuthoritative = 0x0400;

struct Question {
    QString name;
    quint16 type = TypeA;
    quint16 qclass = ClassIN;
};

struct Record {
    QString name;
    quint16 type = TypeA;
    quint16 qclass = ClassIN;
    quint32 ttl = 120;

    QHostAddress address; // A / AAAA
    QString ptrTarget;    // PTR
    QString srvTarget;    // SRV 目标主机名 / SRV target host
    quint16 srvPort = 0;
    quint16 srvPriority = 0;
    quint16 srvWeight = 0;
    QStringList text;     // TXT 原始条目（未合并的字符串）
};

class Message {
public:
    quint16 id = 0;
    quint16 flags = 0;
    QList<Question> questions;
    QList<Record> answers;
    QList<Record> authorities;
    QList<Record> additionals;

    bool isResponse() const { return (flags & FlagResponse) != 0; }

    // 序列化，不启用压缩指针 / Serialize without compression pointers.
    QByteArray toWire() const;
    // 解析，支持压缩指针 / Parse, compression pointers supported.
    static bool fromWire(const QByteArray& data, Message& out);

    static Message makeQuery(const QString& name, quint16 type, bool unicastResponse = false,
                             quint16 id = 0);
    static Record makeARecord(const QString& name, const QHostAddress& ip, quint32 ttl = 120);
    static Record makePtrRecord(const QString& name, const QString& target, quint32 ttl = 120);
    static Record makeSrvRecord(const QString& name, const QString& target, quint16 port,
                                quint32 ttl = 120);
    static Record makeTxtRecord(const QString& name, const QStringList& text, quint32 ttl = 120);

    // 名称工具 / Name helpers.
    static QString normalized(const QString& name); // 小写、去末尾点
    static QString stripLocal(const QString& name);  // 去掉 .local
    static QString instanceOf(const QString& name);  // "Foo._smb._tcp.local" -> "Foo"
    static QString serviceOf(const QString& name);   // "Foo._smb._tcp.local" -> "_smb._tcp"
    static quint16 randomId();
};

// 读取一条域名（pos 起点，nextPos 返回下一个未消耗位置）/ Read one domain name.
bool parseDomainName(const QByteArray& data, int pos, QString& name, int& nextPos);

} // namespace dns
} // namespace gdei

#endif // GDEI_DNS_CODEC_HPP
