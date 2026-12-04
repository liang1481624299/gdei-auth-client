// src/core/LanAssetStore.hpp
// 内网设备本地台账 / Local ledger of LAN devices.
// 以归一化 MAC 为键把「这台机器是谁」记在本地，重启后仍能补全名字与厂商。
// QSettings 持久化，无服务端、无数据库，符合去中心化边界。
// Keyed by normalised MAC so a name survives restarts; QSettings-only, no server.
#ifndef GDEI_LAN_ASSET_STORE_HPP
#define GDEI_LAN_ASSET_STORE_HPP

#include <QDateTime>
#include <QHash>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantMap>

namespace gdei {

// 单台设备的历史档案 / One device's remembered profile.
struct LanAsset {
    QString mac;   // 归一化：小写、无分隔符 / normalised: lowercase, no separators.
    QString ip;    // 最后一次见到的地址 / last known address.
    QString name;  // 最佳显示名（昵称优先，其次主机名）/ best display name.
    QString hostname;
    QString vendor;
    QString peerOs;
    // 是否命中本账号指纹 / whether it matched our own account tag.
    bool accountOwned = false;
    QDateTime firstSeen;
    QDateTime lastSeen;
};

class LanAssetStore : public QObject {
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY changed)

public:
    explicit LanAssetStore(QObject* parent = nullptr);

    // 从 QSettings 载入全部档案 / Load every remembered profile.
    void load();
    // 合并一条记录；有实质变化返回 true / Merge one record; true when something changed.
    bool upsert(const LanAsset& asset);
    // 该 MAC 记住的名字（无记录返回空）/ Remembered name for the MAC, empty when unknown.
    QString nameForMac(const QString& mac) const;
    QVariantMap find(const QString& mac) const;
    // 删除某台设备的历史档案；没有记录返回 false。
    // Forget one device's ledger entry; false when the MAC is unknown.
    bool remove(const QString& mac);
    bool save();
    int count() const { return m_assets.size(); }

    // MAC 归一化：小写并剔除非十六进制字符 / Lowercase, strip non-hex characters.
    static QString normalizeMac(const QString& raw);

signals:
    void changed();

private:
    void scheduleSave();
    void evictIfNeeded();

    QHash<QString, LanAsset> m_assets;
    QTimer m_saveTimer;
    bool m_dirty = false;
};

} // namespace gdei

#endif // GDEI_LAN_ASSET_STORE_HPP
