// src/net/NeighborCache.cpp
// 邻居表读取：Linux 走 /proc/net/arp，Windows 走 GetIpNetTable。
// Neighbour table: /proc/net/arp on Linux, GetIpNetTable on Windows.
#if defined(_WIN32)
// 这里必须用编译器内置宏：Q_OS_WIN 由 Qt 头文件定义，而本块在包含 Qt 之前执行。
// Must use the compiler built-in macro: Q_OS_WIN only exists after Qt headers.
// winsock2 必须先于 windows.h / winsock2 must precede windows.h.
#include <winsock2.h>
#include <windows.h>
#include <iphlpapi.h>
#endif

#include "net/NeighborCache.hpp"

#include <QFile>
#include <QRegularExpression>
#include <QStringList>
#include <QtEndian>

#if defined(Q_OS_WIN)
#include <cstdlib>
#endif

namespace gdei {
namespace {

QString macFromBytes(const quint8* bytes, int len) {
    if (len < 6)
        return {};
    QStringList parts;
    for (int i = 0; i < 6; ++i)
        parts << QStringLiteral("%1").arg(bytes[i], 2, 16, QLatin1Char('0'));
    return parts.join(QLatin1Char(':')).toLower();
}

// 过滤全零、广播与组播 MAC / Drop zero, broadcast and multicast MACs.
bool usefulMac(const QString& mac) {
    if (mac.isEmpty())
        return false;
    if (mac == QStringLiteral("00:00:00:00:00:00") || mac == QStringLiteral("ff:ff:ff:ff:ff:ff"))
        return false;
    if (mac.startsWith(QStringLiteral("01:00:5e")))
        return false;
    if (mac.startsWith(QStringLiteral("33:33")))
        return false;
    if (mac.startsWith(QStringLiteral("ff:")))
        return false;
    return true;
}

} // namespace

QList<NeighborEntry> NeighborCache::snapshot() {
    QList<NeighborEntry> out;

#if defined(Q_OS_LINUX)
    // Flags 0x2 表示已完成解析 / Flags 0x2 means resolved.
    QFile file(QStringLiteral("/proc/net/arp"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return out;
    file.readLine(); // 表头 / Header.
    while (!file.atEnd()) {
        const QString line = QString::fromLatin1(file.readLine()).trimmed();
        if (line.isEmpty())
            continue;
        const QStringList cols =
            line.split(QRegularExpression(QStringLiteral("\\s+")), Qt::SkipEmptyParts);
        if (cols.size() < 4)
            continue;
        if ((cols.at(2).toUInt(nullptr, 16) & 0x2) == 0)
            continue;
        const QString mac = cols.at(3).toLower();
        if (!usefulMac(mac))
            continue;
        NeighborEntry e;
        e.address = QHostAddress(cols.at(0));
        e.mac = mac;
        if (!e.address.isNull())
            out.append(e);
    }
#elif defined(Q_OS_WIN)
    // GetIpNetTable 两步式调用：先问大小再取表 / Two-pass: size first, then the table.
    PMIB_IPNETTABLE table = nullptr;
    DWORD size = 0;
    if (::GetIpNetTable(table, &size, TRUE) == ERROR_INSUFFICIENT_BUFFER) {
        table = static_cast<PMIB_IPNETTABLE>(std::malloc(size));
        if (table && ::GetIpNetTable(table, &size, TRUE) == NO_ERROR) {
            for (DWORD i = 0; i < table->dwNumEntries; ++i) {
                const MIB_IPNETROW& row = table->table[i];
                if (row.dwType != MIB_IPNET_TYPE_DYNAMIC && row.dwType != MIB_IPNET_TYPE_STATIC)
                    continue;
                const QString mac =
                    macFromBytes(reinterpret_cast<const quint8*>(row.bPhysAddr), 6);
                if (!usefulMac(mac))
                    continue;
                NeighborEntry e;
                // dwAddr 为网络字节序，直接构造会得到反序 IP，必须先转主机序。
                // dwAddr is in network byte order; convert before building the address.
                e.address = QHostAddress(static_cast<quint32>(qFromBigEndian<quint32>(row.dwAddr)));
                e.mac = mac;
                out.append(e);
            }
        }
        if (table)
            std::free(table);
    }
#else
    Q_UNUSED(out);
#endif

    return out;
}

QString NeighborCache::defaultGatewayV4() {
#if defined(Q_OS_WIN)
    // 遍历 IPv4 转发表，取「目标 0.0.0.0 / 掩码 0.0.0.0」且度量值最小的一条。
    // Enumerate the IPv4 forwarding table and take the lowest-metric default route.
    PMIB_IPFORWARDTABLE table = nullptr;
    DWORD size = 0;
    if (::GetIpForwardTable(table, &size, TRUE) != ERROR_INSUFFICIENT_BUFFER)
        return {};
    table = static_cast<PMIB_IPFORWARDTABLE>(std::malloc(size));
    if (!table)
        return {};
    QString gateway;
    if (::GetIpForwardTable(table, &size, TRUE) == NO_ERROR) {
        DWORD bestMetric = 0xFFFFFFFF;
        for (DWORD i = 0; i < table->dwNumEntries; ++i) {
            const MIB_IPFORWARDROW& row = table->table[i];
            if (row.dwForwardDest != 0 || row.dwForwardMask != 0)
                continue;
            if (row.dwForwardNextHop == 0)
                continue;
            if (row.dwForwardMetric1 >= bestMetric)
                continue;
            bestMetric = row.dwForwardMetric1;
            gateway = QHostAddress(static_cast<quint32>(
                          qFromBigEndian<quint32>(row.dwForwardNextHop)))
                          .toString();
        }
    }
    std::free(table);
    return gateway;
#elif defined(Q_OS_LINUX)
    // /proc/net/route 第 3 列 = 网关（小端十六进制）/ Gateway is column 3.
    QFile file(QStringLiteral("/proc/net/route"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return {};
    file.readLine(); // 表头 / Header.
    while (!file.atEnd()) {
        const QStringList cols = QString::fromLatin1(file.readLine())
                                     .trimmed()
                                     .split(QLatin1Char(' '), Qt::SkipEmptyParts);
        if (cols.size() < 4)
            continue;
        if (cols.at(1) != QStringLiteral("00000000")) // 目的地址须为 0 / Destination must be 0.
            continue;
        bool ok = false;
        const quint32 raw = cols.at(2).toUInt(&ok, 16);
        if (!ok || raw == 0)
            continue;
        const quint32 ip = (raw & 0xFF) << 24 | (raw & 0xFF00) << 8 | (raw & 0xFF0000) >> 8
                            | (raw >> 24);
        return QHostAddress(ip).toString();
    }
    return {};
#else
    return {};
#endif
}

} // namespace gdei
