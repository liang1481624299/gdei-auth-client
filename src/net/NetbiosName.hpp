// src/net/NetbiosName.hpp
// NetBIOS 名称服务（NBNS）探测 / NetBIOS Name Service (NBNS) probing.
// 用途：从 Windows 主机直接取到「计算机名」，mDNS 覆盖不到的内网机器靠它补名。
// Purpose: read the Windows computer name from NBNS (UDP 137), covering hosts
// that do not answer mDNS.
#ifndef GDEI_NETBIOS_NAME_HPP
#define GDEI_NETBIOS_NAME_HPP

#include <QByteArray>
#include <QString>
#include <QStringList>

namespace gdei {

// NBSTAT 完整结果 / Full NBSTAT payload.
// 名称表里 0x00 唯一名=工作站名，0x00 组名=工作组/域，0x20=文件服务器。
// In the name table: unique 0x00 = workstation, group 0x00 = workgroup/domain.
struct NbstatInfo {
    bool valid = false;
    QString workstation; // 工作站名 / workstation name.
    QString workgroup;   // 工作组或域 / workgroup or domain.
    QString mac;         // 网卡 MAC（大写冒号）/ adapter MAC.
    QStringList names;   // "NAME(XX)" 形式全部条目 / all entries as NAME(XX).
};

class NetbiosName {
public:
    // 构造 NBSTAT 通配（*）查询报文 / Build a NBSTAT wildcard query.
    static QByteArray buildNbstatQuery(quint16 transactionId);

    // 解析 NBSTAT 响应，返回计算机名；失败返回空 / Parse response, empty on failure.
    static QString parseNbstatResponse(const QByteArray& data, quint16 transactionId);

    // 解析完整名称表（名称/工作组/MAC）/ Parse the full name table.
    static NbstatInfo parseNbstatFull(const QByteArray& data, quint16 transactionId);

    // 报文头事务号 / Transaction id in header.
    static quint16 transactionIdOf(const QByteArray& data);
};

} // namespace gdei

#endif // GDEI_NETBIOS_NAME_HPP
