// src/app/DeviceMergeController.hpp
// 门户设备 × 内网发现 × 本地台账 三路合并 / Three-way merge for the Devices tab.
// 门户只给 MAC/IP/时长，局域网发现给名字与厂商，本地台账给历史记忆；
// 合并后「设备」页再也不用显示一串没有名字的 MAC。
// The portal gives MAC/IP/duration, discovery gives names, the ledger gives memory.
#ifndef GDEI_DEVICE_MERGE_CONTROLLER_HPP
#define GDEI_DEVICE_MERGE_CONTROLLER_HPP

#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantList>

namespace gdei {

class DeviceController;
class LanDiscoveryController;
class LanAssetStore;

class DeviceMergeController : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList devices READ devices NOTIFY devicesChanged)
    // 门户当前在线设备（category == "online"），已合并发现名与台账。
    // Portal's currently-online devices (category == "online"), merged with LAN names.
    Q_PROPERTY(QVariantList onlineDevices READ onlineDevices NOTIFY devicesChanged)
    // 已在局域网核实（对端跑本客户端并自报身份）的条数。
    // Rows verified on the LAN (peer runs this client and declared its identity).
    Q_PROPERTY(int matchedCount READ matchedCount NOTIFY countsChanged)
    // 名字来自历史台账（这台此刻不在线）的条数。
    // Rows whose name came from the ledger because the device is offline.
    Q_PROPERTY(int historyCount READ historyCount NOTIFY countsChanged)

    Q_PROPERTY(int onlineCount READ onlineCount NOTIFY countsChanged)

public:
    DeviceMergeController(DeviceController* portal, LanDiscoveryController* lan,
                          LanAssetStore* store, QObject* parent = nullptr);

    QVariantList devices() const { return m_rows; }
    QVariantList onlineDevices() const { return m_onlineRows; }
    int matchedCount() const { return m_matched; }
    int historyCount() const { return m_history; }
    int onlineCount() const { return m_online; }

    // 立即重算一次（合并来源自身变化会自动触发，双保险供 UI 调用）。
    // Recompute now; source changes already trigger this automatically.
    Q_INVOKABLE void refresh();
    // 删除某台设备的本地台账名称记录（不动门户侧）。
    // Forget one device's local ledger name (portal side untouched).
    Q_INVOKABLE bool forgetDevice(const QString& mac);
    // 把当前合并列表导出为 JSON，返回文件路径；失败返回空串。
    // Export the merged list as JSON; empty string on failure.
    Q_INVOKABLE QString exportJson() const;

signals:
    void devicesChanged();
    void countsChanged();

private slots:
    void schedule();
    void rebuild();

private:
    DeviceController* m_portal;
    LanDiscoveryController* m_lan;
    LanAssetStore* m_store;
    QTimer* m_timer;
    QVariantList m_rows;
    QVariantList m_onlineRows;
    int m_matched = 0;
    int m_history = 0;
    int m_online = 0;
    bool m_inRebuild = false;
};

} // namespace gdei

#endif // GDEI_DEVICE_MERGE_CONTROLLER_HPP
