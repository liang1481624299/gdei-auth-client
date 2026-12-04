// src/core/LanAssetStore.cpp
// 内网设备本地台账实现 / LanAssetStore implementation.
#include "core/LanAssetStore.hpp"

#include <QSettings>
#include <QStringList>

#include "core/Constants.hpp"

namespace gdei {

namespace {

// 台账容量上限：超过后淘汰最久未见的记录 / Cap the ledger, drop stalest entries.
constexpr int kMaxAssets = 240;
// 落盘去抖：合并期间会连续 upsert，避免每台设备都写一次配置。
// Debounce persistence so a discovery burst writes settings only once.
constexpr int kSaveDebounceMs = 2000;
constexpr char kGroup[] = "lanAssets";

QString isoOrEmpty(const QDateTime& t) {
    return t.isValid() ? t.toString(Qt::ISODate) : QString();
}

QDateTime parseIso(const QString& v) {
    const QDateTime t = QDateTime::fromString(v, Qt::ISODate);
    return t.isValid() ? t : QDateTime();
}

} // namespace

LanAssetStore::LanAssetStore(QObject* parent)
    : QObject(parent) {
    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(kSaveDebounceMs);
    connect(&m_saveTimer, &QTimer::timeout, this, [this] {
        if (m_dirty)
            save();
    });
}

QString LanAssetStore::normalizeMac(const QString& raw) {
    QString out;
    out.reserve(raw.size());
    for (const QChar c : raw) {
        const QChar lower = c.toLower();
        if ((lower >= QLatin1Char('0') && lower <= QLatin1Char('9'))
            || (lower >= QLatin1Char('a') && lower <= QLatin1Char('f')))
            out.append(lower);
    }
    return out;
}

void LanAssetStore::load() {
    m_assets.clear();
    QSettings s(constants::ORG_NAME, constants::APP_NAME);
    s.beginGroup(QLatin1String(kGroup));
    const QStringList groups = s.childGroups();
    for (const QString& group : groups) {
        s.beginGroup(group);
        LanAsset asset;
        asset.mac = group;
        asset.ip = s.value(QStringLiteral("ip")).toString();
        asset.name = s.value(QStringLiteral("name")).toString();
        asset.hostname = s.value(QStringLiteral("hostname")).toString();
        asset.vendor = s.value(QStringLiteral("vendor")).toString();
        asset.peerOs = s.value(QStringLiteral("peerOs")).toString();
        asset.accountOwned = s.value(QStringLiteral("accountOwned"), false).toBool();
        asset.firstSeen = parseIso(s.value(QStringLiteral("firstSeen")).toString());
        asset.lastSeen = parseIso(s.value(QStringLiteral("lastSeen")).toString());
        s.endGroup();

        if (!asset.mac.isEmpty())
            m_assets.insert(asset.mac, asset);
    }
    s.endGroup();

    m_dirty = false;
    emit changed();
}

bool LanAssetStore::upsert(const LanAsset& asset) {
    const QString mac = normalizeMac(asset.mac);
    if (mac.isEmpty())
        return false;

    const QDateTime now = QDateTime::currentDateTime();
    auto it = m_assets.find(mac);
    bool mutated = false;

    if (it == m_assets.end()) {
        LanAsset fresh = asset;
        fresh.mac = mac;
        fresh.lastSeen = asset.lastSeen.isValid() ? asset.lastSeen : now;
        fresh.firstSeen = asset.firstSeen.isValid() ? asset.firstSeen : fresh.lastSeen;
        m_assets.insert(mac, fresh);
        mutated = true;
    } else {
        LanAsset& existing = it.value();
        if (!asset.ip.isEmpty() && existing.ip != asset.ip) {
            existing.ip = asset.ip;
            mutated = true;
        }
        // 名字只在有新值时才覆盖，避免一次解析失败把历史名字冲掉。
        // Only overwrite the name when a new one arrives, so a failed parse never erases it.
        if (!asset.name.isEmpty() && existing.name != asset.name) {
            existing.name = asset.name;
            mutated = true;
        }
        if (!asset.hostname.isEmpty() && existing.hostname != asset.hostname) {
            existing.hostname = asset.hostname;
            mutated = true;
        }
        if (!asset.vendor.isEmpty() && existing.vendor != asset.vendor) {
            existing.vendor = asset.vendor;
            mutated = true;
        }
        if (!asset.peerOs.isEmpty() && existing.peerOs != asset.peerOs) {
            existing.peerOs = asset.peerOs;
            mutated = true;
        }
        if (existing.accountOwned != asset.accountOwned) {
            existing.accountOwned = asset.accountOwned;
            mutated = true;
        }
        const QDateTime seen = asset.lastSeen.isValid() ? asset.lastSeen : now;
        if (existing.lastSeen != seen) {
            existing.lastSeen = seen;
            mutated = true;
        }
        if (!existing.firstSeen.isValid()) {
            existing.firstSeen = existing.lastSeen;
            mutated = true;
        }
    }

    if (mutated) {
        evictIfNeeded();
        m_dirty = true;
        scheduleSave();
        emit changed();
    }
    return mutated;
}

QString LanAssetStore::nameForMac(const QString& mac) const {
    const auto it = m_assets.find(normalizeMac(mac));
    return it == m_assets.end() ? QString() : it.value().name;
}

QVariantMap LanAssetStore::find(const QString& mac) const {
    const auto it = m_assets.find(normalizeMac(mac));
    QVariantMap map;
    if (it == m_assets.end())
        return map;
    const LanAsset& a = it.value();
    map.insert(QStringLiteral("mac"), a.mac);
    map.insert(QStringLiteral("ip"), a.ip);
    map.insert(QStringLiteral("name"), a.name);
    map.insert(QStringLiteral("hostname"), a.hostname);
    map.insert(QStringLiteral("vendor"), a.vendor);
    map.insert(QStringLiteral("peerOs"), a.peerOs);
    map.insert(QStringLiteral("accountOwned"), a.accountOwned);
    map.insert(QStringLiteral("lastSeen"), isoOrEmpty(a.lastSeen));
    map.insert(QStringLiteral("firstSeen"), isoOrEmpty(a.firstSeen));
    return map;
}

bool LanAssetStore::remove(const QString& mac) {
    const QString key = normalizeMac(mac);
    if (key.isEmpty() || !m_assets.contains(key))
        return false;
    m_assets.remove(key);
    m_dirty = true;
    emit changed();
    save();
    return true;
}

bool LanAssetStore::save() {
    QSettings s(constants::ORG_NAME, constants::APP_NAME);
    // 整组重写，避免淘汰后残留孤儿键 / Rewrite the whole group so evicted keys vanish.
    s.remove(QLatin1String(kGroup));
    s.beginGroup(QLatin1String(kGroup));
    for (const LanAsset& a : m_assets) {
        s.beginGroup(a.mac);
        s.setValue(QStringLiteral("ip"), a.ip);
        s.setValue(QStringLiteral("name"), a.name);
        s.setValue(QStringLiteral("hostname"), a.hostname);
        s.setValue(QStringLiteral("vendor"), a.vendor);
        s.setValue(QStringLiteral("peerOs"), a.peerOs);
        s.setValue(QStringLiteral("accountOwned"), a.accountOwned);
        s.setValue(QStringLiteral("firstSeen"), isoOrEmpty(a.firstSeen));
        s.setValue(QStringLiteral("lastSeen"), isoOrEmpty(a.lastSeen));
        s.endGroup();
    }
    s.endGroup();
    s.sync();
    m_dirty = false;
    return s.status() == QSettings::NoError;
}

void LanAssetStore::scheduleSave() {
    if (!m_saveTimer.isActive())
        m_saveTimer.start();
}

void LanAssetStore::evictIfNeeded() {
    while (m_assets.size() > kMaxAssets) {
        QString oldestMac;
        QDateTime oldest;
        auto it = m_assets.begin();
        while (it != m_assets.end()) {
            if (oldestMac.isEmpty() || it.value().lastSeen < oldest) {
                oldest = it.value().lastSeen;
                oldestMac = it.key();
            }
            ++it;
        }
        if (oldestMac.isEmpty())
            break;
        m_assets.remove(oldestMac);
    }
}

} // namespace gdei
