// src/net/OuiDatabase.hpp
// MAC 厂商库（OUI）：内置 IEEE 注册前缀子集，用于把 MAC 映射到厂商名。
// MAC vendor lookup: a bundled subset of IEEE OUI prefixes, no network call.
// 说明 / Note: 不联网、不带数据库文件；表外的厂商返回空，由 UI 显示「未知厂商」。
#ifndef GDEI_OUI_DATABASE_HPP
#define GDEI_OUI_DATABASE_HPP

#include <QString>

namespace gdei {

class OuiDatabase {
public:
    // 由 MAC 取厂商名；未知返回空 / Vendor name for a MAC, empty when unknown.
    static QString vendorForMac(const QString& mac);

    // 本地管理地址（第二低位为 1，如随机化 MAC / 虚拟机）无厂商含义。
    // Locally administered MACs (randomised/virtual) carry no vendor meaning.
    static bool isLocallyAdministered(const QString& mac);
};

} // namespace gdei

#endif // GDEI_OUI_DATABASE_HPP
