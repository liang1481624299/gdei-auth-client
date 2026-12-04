import QtQuick
import "../theme"
import "../state"
import "../components"

// DeviceDetailPage.qml — 设备详情 / Device detail.
// 对应 design/desktop/device-detail.html；所有字段来自合并后的真实设备行。
AppShell {
    id: root

    current: "devices"
    pageTitle: "设备详情"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
    readonly property var mergedDevice: {
        if (!root.hasBackend) return null
        var mac = String(AppState.selectedDeviceMac || "").toUpperCase()
        if (mac.length === 0) return null
        var rows = app.deviceMerge.devices
        for (var i = 0; i < rows.length; ++i) {
            if (String(rows[i].mac || "").toUpperCase() === mac)
                return rows[i]
        }
        return null
    }
    readonly property var lanDevice: {
        if (!root.hasBackend) return null
        var ip = String(AppState.selectedDeviceIp || "").trim()
        if (ip.length === 0) return null
        var rows = app.lanDiscovery.devices
        for (var i = 0; i < rows.length; ++i) {
            if (String(rows[i].ip || "") === ip)
                return rows[i]
        }
        return null
    }
    readonly property bool isLanRow: root.mergedDevice === null && root.lanDevice !== null
    readonly property var device: root.mergedDevice !== null ? root.mergedDevice : root.lanDevice
    readonly property bool hasDevice: root.device !== null && root.device !== undefined
    readonly property bool isCurrent: {
        if (!root.hasDevice) return false
        var mac = String(root.device.mac || "").toUpperCase()
        var local = String(app.network.localMac || "").toUpperCase()
        return mac.length > 0 && mac === local
    }
    readonly property var recentEvents: {
        if (!root.hasBackend) return []
        var count = app.eventModel.count
        return app.eventModel.recent(4)
    }

    function nameOf() {
        if (!root.hasDevice) return "设备不存在"
        var name = String(root.device.name || "").trim()
        if (name.length > 0) return name
        name = String(root.device.deviceType || "").trim()
        return name.length > 0 ? name : "未知设备"
    }

    function subtitleOf() {
        if (!root.hasDevice) return ""
        var parts = []
        if (root.isCurrent) parts.push("当前设备")
        var os = String(root.device.peerOs || root.device.os || "").trim()
        var vendor = String(root.device.vendor || "").trim()
        if (os.length > 0) parts.push(os)
        if (vendor.length > 0 && vendor !== os) parts.push(vendor)
        if (parts.length === 0) {
            var type = String(root.device.deviceType || "").trim()
            parts.push(type.length > 0 ? type : "门户记录")
        }
        return parts.join(" · ")
    }

    function statusLabel() {
        if (!root.hasDevice) return ""
        if (root.isLanRow)
            return root.device.trusted ? "可信" : (root.device.online ? "在线" : "离线")
        if (root.device.verified) return "可信"
        if (root.device.category === "online") return "在线"
        if (root.device.category === "bound") return "已绑定"
        return "历史"
    }

    function sourceLabel() {
        if (!root.hasDevice) return "—"
        if (root.isLanRow) return "内网发现"
        if (root.device.nameSource === "lan") return "内网发现"
        if (root.device.nameSource === "history") return "本地台账"
        if (root.device.category === "online") return "门户在线"
        if (root.device.category === "bound") return "门户绑定"
        return "门户"
    }

    function valueOr(key) {
        if (!root.hasDevice) return "—"
        var value = String(root.device[key] || "").trim()
        return value.length > 0 ? value : "—"
    }

    function localized(key) {
        if (!key) return ""
        var text = root.hasBackend ? app.i18n.text(key) : key
        return text && text.length > 0 ? text : key
    }

    function eventTime(event) {
        var date = new Date(event.timestamp)
        return isNaN(date.getTime()) ? "" : Qt.formatTime(date, "HH:mm")
    }

    function deleteRecord() {
        if (!root.hasDevice || !root.hasBackend) return false
        return app.deviceMerge.forgetDevice(String(root.device.mac || ""))
    }

    // ==================== 返回 ====================
    Item {
        width: parent.width
        height: 24

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Icon { name: "chevronLeft"; iconSize: 14; tint: Theme.muted; anchors.verticalCenter: parent.verticalCenter }

            Txt {
                text: "返回设备列表"
                size: Theme.textSm
                tone: "muted"
                anchors.verticalCenter: parent.verticalCenter

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.navigationRequested("devices")
                }
            }
        }
    }

    Item { width: 1; height: 8 }

    // ==================== 标题行 ====================
    Item {
        width: parent.width
        height: 48
        visible: root.hasDevice

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14

            Rectangle {
                width: 48
                height: 48
                radius: 12
                color: Theme.brandSoft
                anchors.verticalCenter: parent.verticalCenter

                Icon {
                    anchors.centerIn: parent
                    name: /iPhone|iPad|iOS|Android|手机|移动/i.test(
                              String(root.device ? (root.device.deviceType || "") : ""))
                          ? "phone" : "laptop"
                    iconSize: 17
                    tint: Theme.brand
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Txt { text: root.nameOf(); size: Theme.textXl; weight: Font.DemiBold }
                Txt { text: root.subtitleOf(); size: Theme.textSm; tone: "muted" }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            StatusPill {
                label: root.statusLabel()
                variant: root.device && (root.device.verified || root.device.trusted)
                         ? "success" : "neutral"
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ==================== 设备不存在 ====================
    EmptyState {
        width: parent.width
        height: 240
        visible: !root.hasDevice
        iconName: "laptop"
        title: "设备记录不存在"
        detail: "它可能已从门户或本地台账中移除，请返回列表重新选择。"
        actionLabel: "返回设备列表"
        onActionClicked: root.navigationRequested("devices")
    }

    Item { width: 1; height: 22; visible: root.hasDevice }

    // ==================== 主体两栏 ====================
    Row {
        width: parent.width
        spacing: 16
        visible: root.hasDevice

        // ---- 左栏 ----
        Column {
            width: parent.width - 316
            spacing: 16

            SettingsCard {
                width: parent.width
                title: "设备信息"
                subtitle: "门户与内网发现合并后的设备档案。"

                SettingRow {
                    width: parent.width
                    title: "IPv4 地址"
                    detail: "设备最近一次被记录的地址"
                    AppInput { anchors.fill: parent; text: root.valueOr("ip"); readOnly: true }
                }

                SettingRow {
                    width: parent.width
                    title: "MAC 地址"
                    detail: "物理网卡硬件地址"
                    AppInput { anchors.fill: parent; text: root.valueOr("mac"); readOnly: true }
                }

                SettingRow {
                    width: parent.width
                    title: "默认网关"
                    detail: "仅本机设备可读取系统路由表"
                    AppInput {
                        anchors.fill: parent
                        text: root.isCurrent && app.network.gateway.length > 0
                              ? app.network.gateway : "—"
                        readOnly: true
                    }
                }

                SettingRow {
                    width: parent.width
                    title: "在线时长"
                    detail: "门户返回的本次上网时长"
                    last: true
                    AppInput { anchors.fill: parent; text: root.valueOr("duration"); readOnly: true }
                }
            }

            SettingsCard {
                width: parent.width
                title: "设备操作"
                subtitle: "敏感操作会影响此设备的校园网访问，请确认后执行。"
                danger: true

                SettingRow {
                    width: parent.width
                    title: "仅断开此设备的校园网"
                    detail: "门户尚未提供踢线接口，当前版本不会伪造该操作。"

                    Btn {
                        label: "暂不支持"
                        enabled: false
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                SettingRow {
                    width: parent.width
                    title: "删除本机名称记录"
                    detail: "仅清除本地台账保存的名称，不会修改学校门户。"
                    last: true

                    Btn {
                        label: "删除记录"
                        enabled: root.device && String(root.device.mac || "").length > 0
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: deleteDialog.open()
                    }
                }
            }
        }

        // ---- 右栏 ----
        Column {
            width: 300
            spacing: 16

            // 信任状态
            Rectangle {
                width: parent.width
                height: trustColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: trustColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 18

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "信任状态"; size: Theme.textSm; weight: Font.DemiBold }
                        Badge {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            label: root.device && (root.device.verified || root.device.trusted)
                                   ? "已核实" : "未核实"
                            variant: root.device && (root.device.verified || root.device.trusted)
                                     ? "success" : "neutral"
                        }
                    }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow { width: parent.width; label: "身份来源"; value: root.sourceLabel() }
                        InfoRow {
                            width: parent.width
                            label: "节点类型"
                            value: !root.hasDevice ? "—"
                                 : root.device.self ? "本机客户端"
                                 : (root.isLanRow || root.device.lanKnown) ? "内网发现"
                                 : "门户记录"
                        }
                        InfoRow {
                            width: parent.width
                            label: "账号"
                            value: root.hasDevice && root.device.accountOwned ? "本账号" : "未知"
                        }
                        InfoRow {
                            width: parent.width
                            label: "连接状态"
                            value: !root.hasDevice ? "—"
                                 : root.device.online ? "在线" : "离线"
                        }
                    }
                }
            }

            // 最近动态
            Rectangle {
                width: parent.width
                height: activityCol.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: activityCol
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Txt { text: "最近动态"; size: Theme.textSm; weight: Font.DemiBold; height: 18 }

                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        Repeater {
                            model: root.recentEvents.length > 0
                                   ? root.recentEvents
                                   : [{ titleKey: "", timestamp: 0 }]

                            delegate: Item {
                                width: parent.width
                                height: 17

                                Txt {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.titleKey
                                          ? root.eventTime(modelData) : ""
                                    size: Theme.textXs
                                    tone: "muted"
                                }
                                Txt {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.titleKey
                                          ? root.localized(modelData.titleKey)
                                          : "暂无动态"
                                    size: Theme.textXs
                                    weight: Font.Medium
                                }
                            }
                        }
                    }

                    Item { width: 1; height: 15 }

                    Btn {
                        width: parent.width
                        label: "查看完整日志"
                        onClicked: root.navigationRequested("logs")
                    }
                }
            }
        }
    }

    Toast { id: toast }

    AppConfirm {
        id: deleteDialog
        title: "删除设备名称记录？"
        message: "下次发现该设备时，将重新显示为未知设备。此操作不会断开它的校园网连接。"
        confirmText: "确认删除"
        onConfirmed: {
            if (root.deleteRecord()) {
                toast.flash("已删除本机名称记录")
                root.navigationRequested("devices")
            } else {
                toast.flash("没有可删除的本地记录")
            }
        }
    }
}
