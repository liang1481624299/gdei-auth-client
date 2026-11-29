// src/net/NetbiosName.cpp
// NetBIOS 编解码实现 / NetBIOS codec implementation.
#include "net/NetbiosName.hpp"

#include <QStringList>

#include "net/DnsCodec.hpp"

namespace gdei {
namespace {

constexpr quint16 kTypeNbstat = 0x0021;

// NetBIOS 一级编码：每字节拆成两个 'A'..'P' 字母 / First-level encoding.
QByteArray encodeNetbiosName(const QByteArray& raw16) {
    QByteArray out;
    out.reserve(32);
    for (char c : raw16) {
        const quint8 b = static_cast<quint8>(c);
        out.append(static_cast<char>('A' + ((b >> 4) & 0x0F)));
        out.append(static_cast<char>('A' + (b & 0x0F)));
    }
    return out;
}

quint16 readBE16(const QByteArray& data, int pos) {
    if (pos < 0 || pos + 1 >= data.size())
        return 0;
    return static_cast<quint16>((static_cast<quint16>(static_cast<quint8>(data.at(pos))) << 8)
                                | static_cast<quint8>(data.at(pos + 1)));
}

} // namespace

quint16 NetbiosName::transactionIdOf(const QByteArray& data) {
    return readBE16(data, 0);
}

QByteArray NetbiosName::buildNbstatQuery(quint16 transactionId) {
    QByteArray raw(16, '\0');
    raw[0] = '*'; // 通配名称，请求完整名称表 / Wildcard: ask for the full name table.

    QByteArray out;
    out.append(static_cast<char>((transactionId >> 8) & 0xFF));
    out.append(static_cast<char>(transactionId & 0xFF));
    out.append('\0'); // flags: 查询 / query
    out.append('\0');
    out.append('\0'); // QDCOUNT = 1
    out.append('\1');
    out.append('\0'); // ANCOUNT = 0
    out.append('\0');
    out.append('\0'); // NSCOUNT = 0
    out.append('\0');
    out.append('\0'); // ARCOUNT = 0
    out.append('\0');

    const QByteArray encoded = encodeNetbiosName(raw);
    out.append('\x20'); // 名称长度 32 字节 / Name length.
    out.append(encoded);
    out.append('\0');   // 根 label / Root label.
    out.append('\0');
    out.append('\x21'); // QTYPE = NBSTAT
    out.append('\0');
    out.append('\1');   // QCLASS = IN
    return out;
}

QString NetbiosName::parseNbstatResponse(const QByteArray& data, quint16 transactionId) {
    if (data.size() < 12)
        return {};
    if (transactionIdOf(data) != transactionId)
        return {};

    const quint16 flags = readBE16(data, 2);
    if ((flags & 0x8000) == 0) // 必须是响应 / Must be a response.
        return {};
    if ((flags & 0x000F) != 0) // RCODE 非零 / Non-zero rcode.
        return {};

    const quint16 an = readBE16(data, 6);
    if (an == 0)
        return {};

    int pos = 12;
    QString owner;
    int next = 0;
    if (!dns::parseDomainName(data, pos, owner, next))
        return {};
    pos = next + 4; // QTYPE + QCLASS

    if (!dns::parseDomainName(data, pos, owner, next))
        return {};
    pos = next;
    if (pos + 10 > data.size())
        return {};

    const quint16 type = readBE16(data, pos);
    const quint16 rdlen = readBE16(data, pos + 8);
    pos += 10;
    if (type != kTypeNbstat || pos + rdlen > data.size() || rdlen < 1)
        return {};

    const int names = static_cast<quint8>(data.at(pos));
    int p = pos + 1;
    QString best;
    for (int i = 0; i < names; ++i) {
        if (p + 18 > pos + rdlen)
            break;
        const QByteArray entry = data.mid(p, 18);
        const quint8 suffix = static_cast<quint8>(entry.at(15));
        const quint16 entryFlags = readBE16(entry, 16);
        const bool group = (entryFlags & 0x8000) != 0;
        const QString name = QString::fromLatin1(entry.left(15)).trimmed();
        // 取唯一的 0x00 工作站名，跳过组名（工作组 / 域）/ Prefer the unique workstation name.
        if (!group && suffix == 0x00 && !name.isEmpty() && best.isEmpty())
            best = name;
        p += 18;
    }
    return best;
}

NbstatInfo NetbiosName::parseNbstatFull(const QByteArray& data, quint16 transactionId) {
    NbstatInfo info;
    if (data.size() < 12)
        return info;
    if (transactionIdOf(data) != transactionId)
        return info;

    const quint16 flags = readBE16(data, 2);
    if ((flags & 0x8000) == 0 || (flags & 0x000F) != 0)
        return info;

    if (readBE16(data, 6) == 0)
        return info;

    int pos = 12;
    QString owner;
    int next = 0;
    if (!dns::parseDomainName(data, pos, owner, next))
        return info;
    pos = next + 4;
    if (!dns::parseDomainName(data, pos, owner, next))
        return info;
    pos = next;
    if (pos + 10 > data.size())
        return info;

    const quint16 type = readBE16(data, pos);
    const quint16 rdlen = readBE16(data, pos + 8);
    pos += 10;
    if (type != kTypeNbstat || pos + rdlen > data.size() || rdlen < 1)
        return info;

    const int names = static_cast<quint8>(data.at(pos));
    int p = pos + 1;
    for (int i = 0; i < names; ++i) {
        if (p + 18 > pos + rdlen)
            break;
        const QByteArray entry = data.mid(p, 18);
        const quint8 suffix = static_cast<quint8>(entry.at(15));
        const quint16 entryFlags = readBE16(entry, 16);
        const bool group = (entryFlags & 0x8000) != 0;
        const QString name = QString::fromLatin1(entry.left(15)).trimmed();
        if (!name.isEmpty()) {
            info.names << QStringLiteral("%1(%2%3)")
                              .arg(name,
                                   QString::number(suffix, 16).rightJustified(2, QLatin1Char('0'))
                                       .toUpper(),
                                   group ? QStringLiteral("*") : QString());
            // 组名的 0x00 后缀即工作组或域 / Group 0x00 entry is the workgroup.
            if (group && suffix == 0x00 && info.workgroup.isEmpty())
                info.workgroup = name;
            if (!group && suffix == 0x00 && info.workstation.isEmpty())
                info.workstation = name;
        }
        p += 18;
    }

    // 名称表后面紧跟 6 字节 MAC / The MAC follows the name table.
    if (pos + rdlen + 6 <= data.size()) {
        QStringList parts;
        for (int i = 0; i < 6; ++i) {
            parts << QString::number(static_cast<quint8>(data.at(pos + rdlen + i)), 16)
                         .rightJustified(2, QLatin1Char('0'))
                         .toUpper();
        }
        const QString mac = parts.join(QLatin1Char(':'));
        if (mac != QStringLiteral("00:00:00:00:00:00"))
            info.mac = mac;
    }

    info.valid = !info.workstation.isEmpty() || !info.names.isEmpty();
    return info;
}

} // namespace gdei
