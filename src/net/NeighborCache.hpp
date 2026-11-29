// src/net/NeighborCache.hpp
// 本机邻居（ARP）表快照 / Local neighbour (ARP) cache snapshot.
// 纯被动读取，不产生任何扫描流量 / Purely passive, generates zero scan traffic.
#ifndef GDEI_NEIGHBOR_CACHE_HPP
#define GDEI_NEIGHBOR_CACHE_HPP

#include <QHostAddress>
#include <QList>
#include <QString>

namespace gdei {

struct NeighborEntry {
    QHostAddress address;
    QString mac; // "aa:bb:cc:dd:ee:ff"；未知为空 / empty when unknown.
};

class NeighborCache {
public:
    // 返回已完成解析的邻居条目 / Entries whose MAC has been resolved.
    static QList<NeighborEntry> snapshot();

    // 本机默认网关 IPv4；取不到返回空 / Default IPv4 gateway, empty when unknown.
    static QString defaultGatewayV4();
};

} // namespace gdei

#endif // GDEI_NEIGHBOR_CACHE_HPP
