// src/net/OuiDatabase.cpp
// 内置 OUI 表 / bundled OUI table. 只覆盖内网常见厂商，表外返回空。
#include "net/OuiDatabase.hpp"

#include <QHash>
#include <QStringList>

namespace gdei {
namespace {

// 前缀按小写冒号写法 / Prefixes in lowercase colon form.
struct OuiEntry {
    const char* prefix;
    const char* vendor;
};

const OuiEntry kOuiTable[] = {
    // Apple
    {"00:03:93", "Apple"}, {"00:0a:27", "Apple"}, {"00:0a:95", "Apple"},
    {"00:1b:63", "Apple"}, {"00:1e:c2", "Apple"}, {"00:25:00", "Apple"},
    {"3c:07:54", "Apple"}, {"68:ab:1e", "Apple"}, {"78:31:c1", "Apple"},
    {"a4:83:e7", "Apple"}, {"ac:bc:32", "Apple"}, {"f0:18:98", "Apple"},
    {"8c:85:90", "Apple"}, {"04:0c:ce", "Apple"}, {"28:cf:e9", "Apple"},
    {"40:6c:8f", "Apple"}, {"70:11:24", "Apple"}, {"90:72:40", "Apple"},
    {"98:01:a7", "Apple"}, {"b8:8d:12", "Apple"}, {"f4:f1:5a", "Apple"},
    {"dc:2b:2a", "Apple"}, {"a8:66:7f", "Apple"}, {"f0:99:bf", "Apple"},
    // Samsung
    {"00:12:fb", "Samsung"}, {"00:15:99", "Samsung"}, {"00:16:32", "Samsung"},
    {"00:1d:25", "Samsung"}, {"34:14:5f", "Samsung"}, {"5c:0a:5b", "Samsung"},
    {"78:1f:db", "Samsung"}, {"8c:77:12", "Samsung"}, {"e8:50:8b", "Samsung"},
    {"d0:22:be", "Samsung"}, {"38:aa:3c", "Samsung"},
    // Huawei / Honor
    {"00:e0:fc", "Huawei"}, {"08:19:a6", "Huawei"}, {"48:46:fb", "Huawei"},
    {"5c:7d:5e", "Huawei"}, {"70:72:3c", "Huawei"}, {"ac:e2:15", "Huawei"},
    {"f4:9f:f3", "Huawei"}, {"2c:ab:00", "Huawei"}, {"00:46:4b", "Huawei"},
    {"d0:7a:b5", "Huawei"}, {"c8:94:bb", "Huawei"},
    // Xiaomi / Redmi
    {"28:6c:07", "Xiaomi"}, {"34:ce:00", "Xiaomi"}, {"50:8f:4c", "Xiaomi"},
    {"64:b4:73", "Xiaomi"}, {"78:11:dc", "Xiaomi"}, {"8c:be:be", "Xiaomi"},
    {"9c:99:a0", "Xiaomi"}, {"a4:da:22", "Xiaomi"}, {"f8:1a:67", "Xiaomi"},
    {"20:82:c0", "Xiaomi"}, {"7c:1d:d9", "Xiaomi"}, {"98:fa:e3", "Xiaomi"},
    // Intel
    {"00:1b:21", "Intel"}, {"00:1e:67", "Intel"}, {"00:21:6a", "Intel"},
    {"34:02:86", "Intel"}, {"3c:97:0e", "Intel"}, {"44:85:00", "Intel"},
    {"68:17:29", "Intel"}, {"8c:16:45", "Intel"}, {"a0:36:9f", "Intel"},
    {"ac:7b:a1", "Intel"}, {"e4:b3:18", "Intel"}, {"f8:16:54", "Intel"},
    // Realtek / Broadcom
    {"00:e0:4c", "Realtek"}, {"00:10:18", "Broadcom"}, {"00:0d:b9", "Broadcom"},
    // Ubiquiti / MikroTik
    {"00:15:6d", "Ubiquiti"}, {"04:18:d6", "Ubiquiti"}, {"24:5a:4c", "Ubiquiti"},
    {"68:d7:9a", "Ubiquiti"}, {"78:8a:20", "Ubiquiti"}, {"e0:63:da", "Ubiquiti"},
    {"00:0c:42", "MikroTik"}, {"4c:5e:0c", "MikroTik"}, {"6c:3b:6b", "MikroTik"},
    {"74:4d:28", "MikroTik"}, {"c8:2a:dd", "MikroTik"}, {"dc:2c:6e", "MikroTik"},
    // TP-Link / Mercury
    {"00:1d:0f", "TP-Link"}, {"00:23:cd", "TP-Link"}, {"14:cc:20", "TP-Link"},
    {"30:de:4b", "TP-Link"}, {"50:c7:bf", "TP-Link"}, {"54:c8:0f", "TP-Link"},
    {"a0:f3:c1", "TP-Link"}, {"b0:be:76", "TP-Link"}, {"c0:25:e9", "TP-Link"},
    {"ec:08:6b", "TP-Link"}, {"ec:17:2f", "TP-Link"}, {"f4:f2:6d", "TP-Link"},
    {"98:da:c4", "TP-Link"}, {"9c:a2:f4", "TP-Link"},
    // D-Link / Tenda
    {"00:05:5d", "D-Link"}, {"00:0d:88", "D-Link"}, {"00:17:9a", "D-Link"},
    {"00:1b:11", "D-Link"}, {"00:1e:58", "D-Link"}, {"1c:bd:b9", "D-Link"},
    {"5c:d9:98", "D-Link"}, {"b8:a3:86", "D-Link"}, {"c8:d3:a3", "D-Link"},
    {"f0:7d:68", "D-Link"}, {"c8:3a:35", "Tenda"},
    // Netgear
    {"00:09:5b", "Netgear"}, {"00:0f:b5", "Netgear"}, {"00:14:6c", "Netgear"},
    {"00:1b:2f", "Netgear"}, {"20:0c:c8", "Netgear"}, {"20:4e:7f", "Netgear"},
    {"2c:b0:5d", "Netgear"}, {"44:94:fc", "Netgear"}, {"6c:b0:ce", "Netgear"},
    {"84:1b:5e", "Netgear"}, {"9c:3d:cf", "Netgear"}, {"c0:3f:0e", "Netgear"},
    {"e0:46:9a", "Netgear"}, {"a0:40:a0", "Netgear"},
    // ASUS
    {"00:0c:6e", "ASUS"}, {"00:11:2f", "ASUS"}, {"00:15:f2", "ASUS"},
    {"00:1b:fc", "ASUS"}, {"00:1f:c6", "ASUS"}, {"04:d4:c4", "ASUS"},
    {"08:60:6e", "ASUS"}, {"1c:87:2c", "ASUS"}, {"2c:56:dc", "ASUS"},
    {"30:5a:3a", "ASUS"}, {"38:d5:47", "ASUS"}, {"40:16:3e", "ASUS"},
    {"50:46:5d", "ASUS"}, {"54:04:a6", "ASUS"}, {"60:45:cb", "ASUS"},
    {"70:4d:7b", "ASUS"}, {"74:d0:2b", "ASUS"}, {"88:d7:f6", "ASUS"},
    {"9c:5c:8e", "ASUS"}, {"ac:22:0b", "ASUS"}, {"b0:6e:bf", "ASUS"},
    {"bc:ee:7b", "ASUS"}, {"d0:17:c2", "ASUS"}, {"d8:50:e6", "ASUS"},
    {"e0:3f:49", "ASUS"}, {"ec:4d:47", "ASUS"}, {"f4:32:3d", "ASUS"},
    {"f8:32:e4", "ASUS"},
    // Cisco
    {"00:00:0c", "Cisco"}, {"00:1a:a0", "Cisco"}, {"00:1b:d4", "Cisco"},
    {"00:22:6b", "Cisco"}, {"00:24:98", "Cisco"}, {"00:26:0b", "Cisco"},
    {"2c:3f:38", "Cisco"}, {"40:b4:cd", "Cisco"}, {"58:ac:78", "Cisco"},
    {"70:db:98", "Cisco"}, {"a4:6c:2a", "Cisco"}, {"c4:7d:4f", "Cisco"},
    {"d0:c7:89", "Cisco"}, {"e0:0e:da", "Cisco"}, {"f0:9e:63", "Cisco"},
    // Dell / HP / Lenovo
    {"00:08:74", "Dell"}, {"00:14:22", "Dell"}, {"00:21:9b", "Dell"},
    {"00:24:e8", "Dell"}, {"18:03:73", "Dell"}, {"24:b6:fd", "Dell"},
    {"34:17:eb", "Dell"}, {"44:a8:42", "Dell"}, {"54:9f:35", "Dell"},
    {"78:2b:cb", "Dell"}, {"84:2b:2b", "Dell"}, {"90:b1:1c", "Dell"},
    {"b0:83:fe", "Dell"}, {"bc:30:5b", "Dell"}, {"d4:be:d9", "Dell"},
    {"f8:b1:56", "Dell"},
    {"00:1f:29", "HP"}, {"00:25:b3", "HP"}, {"34:64:a9", "HP"},
    {"3c:d9:2b", "HP"}, {"6c:c2:17", "HP"}, {"94:57:a5", "HP"},
    {"a0:48:1c", "HP"}, {"b8:af:67", "HP"}, {"d8:9d:67", "HP"},
    {"68:f7:28", "Lenovo"}, {"54:e1:ad", "Lenovo"}, {"a4:bb:6d", "Lenovo"},
    // 虚拟化 / 容器 / 实验环境
    {"00:0c:29", "VMware"}, {"00:50:56", "VMware"}, {"00:05:69", "VMware"},
    {"00:1c:14", "VMware"}, {"08:00:27", "VirtualBox"}, {"52:54:00", "QEMU/KVM"},
    {"00:15:5d", "Hyper-V"}, {"00:16:3e", "Xen"},
    // 单板 / IoT / 嵌入式
    {"b8:27:eb", "Raspberry Pi"}, {"dc:a6:32", "Raspberry Pi"},
    {"e4:5f:01", "Raspberry Pi"}, {"d8:3a:dd", "Raspberry Pi"},
    {"24:0a:c4", "Espressif"}, {"24:6f:28", "Espressif"}, {"30:ae:a4", "Espressif"},
    {"3c:71:bf", "Espressif"}, {"5c:cf:7f", "Espressif"}, {"84:0d:8e", "Espressif"},
    {"84:f3:eb", "Espressif"}, {"a0:20:a6", "Espressif"}, {"b4:e6:2d", "Espressif"},
    {"cc:50:e3", "Espressif"}, {"dc:4f:22", "Espressif"}, {"ec:fa:bc", "Espressif"},
    // 智能家居 / 影音
    {"3c:5a:b4", "Google"}, {"94:eb:2c", "Google"}, {"f4:f5:d8", "Google"},
    {"54:60:09", "Google"}, {"44:65:0d", "Amazon"}, {"68:37:e9", "Amazon"},
    {"74:c2:46", "Amazon"}, {"f0:27:2d", "Amazon"}, {"fc:65:de", "Amazon"},
    {"00:0e:58", "Sonos"}, {"b0:a7:37", "Roku"}, {"cc:6d:a0", "Roku"},
    {"00:13:a9", "Sony"}, {"30:f9:ed", "Sony"}, {"78:84:3c", "Sony"},
    {"00:1e:75", "LG"}, {"10:f9:6f", "LG"}, {"2c:54:cf", "LG"},
    {"58:a2:b5", "LG"}, {"a8:16:b2", "LG"}, {"c4:36:6c", "LG"},
    // 存储 / 网络附加存储
    {"00:11:32", "Synology"}, {"90:09:d0", "Synology"}, {"bc:24:11", "Synology"}, {"00:08:9b", "QNAP"},
    {"24:5e:be", "QNAP"}, {"00:90:a9", "Western Digital"}, {"00:14:ee", "Western Digital"},
    // 监控 / 打印机 / 其他
    {"44:19:b6", "Hikvision"}, {"4c:bd:8f", "Hikvision"}, {"54:c4:15", "Hikvision"},
    {"bc:ad:28", "Hikvision"}, {"c0:56:e3", "Hikvision"},
    {"3c:ef:8c", "Dahua"}, {"90:02:a9", "Dahua"}, {"e0:50:8b", "Dahua"},
    {"4c:11:bf", "Dahua"},
    {"00:80:77", "Brother"}, {"30:05:5c", "Brother"},
    {"00:00:48", "Epson"}, {"44:d2:44", "Epson"},
    {"00:03:ff", "Microsoft"}, {"00:0d:3a", "Microsoft"}, {"28:18:78", "Microsoft"},
    {"7c:1e:52", "Microsoft"}, {"c8:3f:26", "Microsoft"},
    {"00:15:eb", "ZTE"}, {"34:4b:50", "ZTE"},
};

QString normalizedPrefix(const QString& mac) {
    QString mac16;
    for (QChar c : mac) {
        if (c.isLetter() || c.isDigit()) {
            mac16.append(c.toLower());
            if (mac16.size() == 12)
                break;
        }
    }
    if (mac16.size() < 6)
        return {};
    // 取前三字节，转回 "xx:xx:xx" / First three bytes as xx:xx:xx.
    return mac16.left(6).insert(2, QLatin1Char(':')).insert(5, QLatin1Char(':'));
}

} // namespace

bool OuiDatabase::isLocallyAdministered(const QString& mac) {
    const QString prefix = normalizedPrefix(mac);
    if (prefix.size() != 8)
        return false;
    bool ok = false;
    // 本地管理位在「第一字节的 bit1」，即 0x02 / The U/L bit lives in the first byte.
    const int first = prefix.left(2).toInt(&ok, 16);
    if (!ok)
        return false;
    return (first & 0x02) != 0;
}

QString OuiDatabase::vendorForMac(const QString& mac) {
    const QString prefix = normalizedPrefix(mac);
    if (prefix.isEmpty())
        return {};
    if (isLocallyAdministered(mac))
        return QStringLiteral("虚拟/随机 MAC"); // Virtual or randomised.
    static const QHash<QString, QString> table = [] {
        QHash<QString, QString> map;
        for (const OuiEntry& entry : kOuiTable)
            map.insert(QString::fromLatin1(entry.prefix), QString::fromLatin1(entry.vendor));
        return map;
    }();
    return table.value(prefix);
}

} // namespace gdei
