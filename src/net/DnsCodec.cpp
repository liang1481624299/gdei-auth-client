// src/net/DnsCodec.cpp
// DNS 编解码实现 / DNS codec implementation.
// 全部按 RFC1035 大端序处理，TXT 单条上限 255 字节。/ RFC1035 big-endian throughout.
#include "net/DnsCodec.hpp"

#include <QRandomGenerator>

namespace gdei {
namespace dns {
namespace {

// 追加域名，label 逐个写入，末尾 0 / Append a domain name label by label.
bool appendName(QByteArray& out, const QString& name) {
    const QString norm = name.endsWith(QLatin1Char('.')) ? name.chopped(1) : name;
    if (norm.isEmpty()) {
        out.append('\0');
        return true;
    }
    const QStringList labels = norm.split(QLatin1Char('.'), Qt::SkipEmptyParts);
    if (labels.size() > 64)
        return false;

    int total = 0;
    for (const QString& label : labels) {
        const QByteArray utf8 = label.toUtf8();
        if (utf8.size() > 63)
            return false;
        total += utf8.size() + 1;
        out.append(static_cast<char>(utf8.size()));
        out.append(utf8);
        if (total > 250)
            return false;
    }
    out.append('\0');
    return true;
}

// 大端序写入 / Big-endian writers.
void putU16(QByteArray& out, quint16 v) {
    out.append(static_cast<char>((v >> 8) & 0xFF));
    out.append(static_cast<char>(v & 0xFF));
}

quint16 readU16(const QByteArray& data, int pos) {
    if (pos < 0 || pos + 1 >= data.size())
        return 0;
    return static_cast<quint16>((static_cast<quint16>(static_cast<quint8>(data.at(pos))) << 8)
                                | static_cast<quint8>(data.at(pos + 1)));
}

quint32 readU32(const QByteArray& data, int pos) {
    if (pos < 0 || pos + 3 >= data.size())
        return 0;
    return (static_cast<quint32>(static_cast<quint8>(data.at(pos))) << 24)
           | (static_cast<quint32>(static_cast<quint8>(data.at(pos + 1))) << 16)
           | (static_cast<quint32>(static_cast<quint8>(data.at(pos + 2))) << 8)
           | static_cast<quint32>(static_cast<quint8>(data.at(pos + 3)));
}

// TXT 内容：长度前缀的字符串序列 / TXT rdata as length-prefixed strings.
void appendTxtStrings(QByteArray& rdata, const QStringList& text) {
    for (const QString& entry : text) {
        QByteArray utf8 = entry.toUtf8();
        if (utf8.size() > 255)
            utf8.truncate(255);
        rdata.append(static_cast<char>(utf8.size()));
        rdata.append(utf8);
    }
    if (rdata.isEmpty())
        rdata.append('\0');
}

bool encodeRecord(QByteArray& out, const Record& rec) {
    if (!appendName(out, rec.name))
        return false;
    putU16(out, rec.type);
    putU16(out, rec.qclass);
    out.append(static_cast<char>((rec.ttl >> 24) & 0xFF));
    out.append(static_cast<char>((rec.ttl >> 16) & 0xFF));
    out.append(static_cast<char>((rec.ttl >> 8) & 0xFF));
    out.append(static_cast<char>(rec.ttl & 0xFF));

    QByteArray rdata;
    switch (rec.type) {
    case TypeA: {
        const quint32 ip4 = rec.address.toIPv4Address();
        rdata.append(static_cast<char>((ip4 >> 24) & 0xFF));
        rdata.append(static_cast<char>((ip4 >> 16) & 0xFF));
        rdata.append(static_cast<char>((ip4 >> 8) & 0xFF));
        rdata.append(static_cast<char>(ip4 & 0xFF));
        break;
    }
    case TypeAAAA: {
        const Q_IPV6ADDR ip6 = rec.address.toIPv6Address();
        for (int i = 0; i < 16; ++i)
            rdata.append(static_cast<char>(ip6.c[i]));
        break;
    }
    case TypePTR:
        if (!appendName(rdata, rec.ptrTarget))
            return false;
        break;
    case TypeSRV:
        putU16(rdata, rec.srvPriority);
        putU16(rdata, rec.srvWeight);
        putU16(rdata, rec.srvPort);
        if (!appendName(rdata, rec.srvTarget))
            return false;
        break;
    case TypeTXT:
        appendTxtStrings(rdata, rec.text);
        break;
    default:
        return false;
    }
    putU16(out, static_cast<quint16>(rdata.size()));
    out.append(rdata);
    return true;
}

// 解码 rdata / Decode rdata.
void decodeRecord(Record& rec, const QByteArray& data, int rdataPos, int rdlen) {
    const int end = rdataPos + rdlen;
    switch (rec.type) {
    case TypeA:
        if (rdlen == 4)
            rec.address = QHostAddress(static_cast<quint32>(readU32(data, rdataPos)));
        break;
    case TypeAAAA:
        if (rdlen == 16) {
            quint8 buf[16];
            for (int i = 0; i < 16; ++i)
                buf[i] = static_cast<quint8>(data.at(rdataPos + i));
            rec.address = QHostAddress(buf);
        }
        break;
    case TypePTR: {
        QString target;
        int next = 0;
        if (parseDomainName(data, rdataPos, target, next) && next <= end)
            rec.ptrTarget = target;
        break;
    }
    case TypeSRV:
        if (rdlen >= 7) {
            rec.srvPriority = readU16(data, rdataPos);
            rec.srvWeight = readU16(data, rdataPos + 2);
            rec.srvPort = readU16(data, rdataPos + 4);
            QString target;
            int next = 0;
            if (parseDomainName(data, rdataPos + 6, target, next))
                rec.srvTarget = target;
        }
        break;
    case TypeTXT: {
        int pos = rdataPos;
        while (pos < end) {
            const int len = static_cast<quint8>(data.at(pos));
            ++pos;
            if (len == 0)
                continue;
            if (pos + len > end)
                break;
            const QString entry = QString::fromUtf8(data.mid(pos, len));
            if (!entry.isEmpty())
                rec.text << entry;
            pos += len;
        }
        break;
    }
    default:
        break;
    }
}

} // namespace

bool parseDomainName(const QByteArray& data, int pos, QString& name, int& nextPos) {
    name.clear();
    QStringList labels;
    int p = pos;
    bool jumped = false;
    int hops = 0;

    while (true) {
        if (p < 0 || p >= data.size())
            return false;
        const quint8 len = static_cast<quint8>(data.at(p));
        if (len == 0) {
            ++p;
            break;
        }
        if ((len & 0xC0) == 0xC0) { // 压缩指针 / Compression pointer.
            if (p + 1 >= data.size())
                return false;
            const quint16 ptr =
                static_cast<quint16>(((len & 0x3F) << 8) | static_cast<quint8>(data.at(p + 1)));
            if (!jumped) {
                nextPos = p + 2;
                jumped = true;
            }
            if (++hops > 32 || ptr >= static_cast<quint16>(data.size()))
                return false;
            p = static_cast<int>(ptr);
            continue;
        }
        if ((len & 0xC0) != 0) // 保留 label 类型 / Reserved label type.
            return false;
        if (p + 1 + static_cast<int>(len) > data.size())
            return false;
        labels << QString::fromUtf8(data.mid(p + 1, static_cast<int>(len)));
        p += 1 + static_cast<int>(len);
        if (labels.size() > 64)
            return false;
    }
    if (!jumped)
        nextPos = p;
    name = labels.join(QLatin1Char('.'));
    return true;
}

QByteArray Message::toWire() const {
    QByteArray out;
    out.reserve(256);
    putU16(out, id);
    putU16(out, flags);
    putU16(out, static_cast<quint16>(questions.size()));
    putU16(out, static_cast<quint16>(answers.size()));
    putU16(out, static_cast<quint16>(authorities.size()));
    putU16(out, static_cast<quint16>(additionals.size()));

    for (const Question& q : questions) {
        if (!appendName(out, q.name))
            return {};
        putU16(out, q.type);
        putU16(out, q.qclass);
    }

    const QList<const QList<Record>*> sections{&answers, &authorities, &additionals};
    for (const QList<Record>* section : sections) {
        for (const Record& rec : *section) {
            if (!encodeRecord(out, rec))
                return {};
        }
    }
    return out;
}

bool Message::fromWire(const QByteArray& data, Message& out) {
    if (data.size() < 12)
        return false;
    out = Message{};
    out.id = readU16(data, 0);
    out.flags = readU16(data, 2);

    const quint16 qd = readU16(data, 4);
    const quint16 an = readU16(data, 6);
    const quint16 ns = readU16(data, 8);
    const quint16 ar = readU16(data, 10);
    if (qd > 64 || an > 256 || ns > 256 || ar > 256)
        return false;

    int pos = 12;
    for (quint16 i = 0; i < qd; ++i) {
        Question q;
        int next = 0;
        if (!parseDomainName(data, pos, q.name, next))
            return false;
        pos = next;
        if (pos + 3 >= data.size())
            return false;
        q.type = readU16(data, pos);
        q.qclass = readU16(data, pos + 2);
        pos += 4;
        out.questions.append(q);
    }

    auto readSection = [&](QList<Record>& section, quint16 count) -> bool {
        for (quint16 i = 0; i < count; ++i) {
            Record rec;
            int next = 0;
            if (!parseDomainName(data, pos, rec.name, next))
                return false;
            pos = next;
            if (pos + 9 >= data.size())
                return false;
            rec.type = readU16(data, pos);
            rec.qclass = readU16(data, pos + 2);
            rec.ttl = readU32(data, pos + 4);
            const quint16 rdlen = readU16(data, pos + 8);
            pos += 10;
            if (pos + static_cast<int>(rdlen) > data.size())
                return false;
            decodeRecord(rec, data, pos, static_cast<int>(rdlen));
            pos += static_cast<int>(rdlen);
            section.append(rec);
        }
        return true;
    };

    if (!readSection(out.answers, an))
        return false;
    if (!readSection(out.authorities, ns))
        return false;
    if (!readSection(out.additionals, ar))
        return false;
    return true;
}

Message Message::makeQuery(const QString& name, quint16 type, bool unicastResponse, quint16 id) {
    Message m;
    m.id = id;
    m.flags = 0;
    Question q;
    q.name = name;
    q.type = type;
    q.qclass = unicastResponse ? ClassINUnicast : ClassIN;
    m.questions.append(q);
    return m;
}

Record Message::makeARecord(const QString& name, const QHostAddress& ip, quint32 ttl) {
    Record r;
    r.name = name;
    r.type = TypeA;
    r.address = ip;
    r.ttl = ttl;
    return r;
}

Record Message::makePtrRecord(const QString& name, const QString& target, quint32 ttl) {
    Record r;
    r.name = name;
    r.type = TypePTR;
    r.ptrTarget = target;
    r.ttl = ttl;
    return r;
}

Record Message::makeSrvRecord(const QString& name, const QString& target, quint16 port,
                              quint32 ttl) {
    Record r;
    r.name = name;
    r.type = TypeSRV;
    r.srvTarget = target;
    r.srvPort = port;
    r.ttl = ttl;
    return r;
}

Record Message::makeTxtRecord(const QString& name, const QStringList& text, quint32 ttl) {
    Record r;
    r.name = name;
    r.type = TypeTXT;
    r.text = text;
    r.ttl = ttl;
    return r;
}

QString Message::normalized(const QString& name) {
    QString n = name.trimmed();
    while (n.endsWith(QLatin1Char('.')))
        n.chop(1);
    return n.toLower();
}

QString Message::stripLocal(const QString& name) {
    const QString n = normalized(name);
    if (n.endsWith(QStringLiteral(".local")))
        return n.chopped(6);
    return n;
}

QString Message::serviceOf(const QString& name) {
    const QStringList labels = normalized(name).split(QLatin1Char('.'), Qt::SkipEmptyParts);
    for (int i = 0; i < labels.size(); ++i) {
        if (!labels.at(i).startsWith(QLatin1Char('_')))
            continue;
        QString svc = labels.at(i);
        if (i + 1 < labels.size() && labels.at(i + 1).startsWith(QLatin1Char('_')))
            svc += QLatin1Char('.') + labels.at(i + 1);
        return svc;
    }
    return QString();
}

QString Message::instanceOf(const QString& name) {
    const QStringList labels = normalized(name).split(QLatin1Char('.'), Qt::SkipEmptyParts);
    QStringList head;
    for (const QString& label : labels) {
        if (label.startsWith(QLatin1Char('_')) || label == QStringLiteral("local"))
            break;
        head << label;
    }
    return head.join(QLatin1Char('.'));
}

quint16 Message::randomId() {
    return static_cast<quint16>(QRandomGenerator::global()->bounded(0xFFFF));
}

} // namespace dns
} // namespace gdei
