import QtQuick
import "../theme"
import "../state"
import "../components"

// DevicesPage.qml — 设备管理 / Device management.
// 对应 design/desktop/devices.html：汇总卡 + 分段筛选 + 设备表格。
// 数据全部来自 DeviceMergeController（门户 × 内网发现 × 本地台账）。
AppShell {
    id: root

    current: "devices"
    pageTitle: "设备管理"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
    property string filterMode: "all"   // all | ledger | untrusted

    readonly property var allDevices: root.hasBackend ? app.deviceMerge.devices : []
    readonly property int onlineCount: root.hasBackend ? app.deviceMerge.onlineDevices.length : 0
    readonly property int trustedCount: root.hasBackend ? app.deviceMerge.matchedCount : 0
    readonly property int historyCount: root.hasBackend ? app.deviceMerge.historyCount : 0
    readonly property int totalCount: root.allDevices.length
    readonly property int untrustedCount: Math.max(0, root.totalCount - root.trustedCount)

    readonly property var visibleDevices: {
        var out = []
        var query = searchInput.text.trim().toLowerCase()
        for (var i = 0; i < root.allDevices.length; ++i) {
            var row = root.allDevices[i]
            if (root.filterMode === "ledger"
                    && row.nameSource !== "history"
                    && row.category !== "history")
                continue
            if (root.filterMode === "untrusted" && row.verified)
                continue
            if (query.length > 0) {
                var haystack = [row.name, row.deviceType, row.ip, row.mac,
                                row.hostname, row.vendor, row.peerOs]
                        .join(" ").toLowerCase()
                if (haystack.indexOf(query) < 0)
                    continue
            }
            out.push(row)
        }
        return out
    }

    function nameOf(row) {
        var name = String(row.name || "").trim()
        if (name.length > 0) return name
        name = String(row.deviceType || "").trim()
        return name.length > 0 ? name : "未知设备"
    }

    function detailOf(row) {
        var parts = []
        var os = String(row.peerOs || row.os || "").trim()
        var vendor = String(row.vendor || "").trim()
        if (os.length > 0) parts.push(os)
        if (vendor.length > 0 && vendor !== os) parts.push(vendor)
        if (parts.length === 0) {
            var type = String(row.deviceType || "").trim()
            if (type.length > 0) parts.push(type)
        }
        return parts.length > 0 ? parts.join(" · ") : "门户记录"
    }

    function iconOf(row) {
        var text = String(row.deviceType || "") + String(row.peerOs || "")
                 + String(row.os || "")
        return /iPhone|iPad|iOS|Android|手机|移动/i.test(text) ? "phone" : "laptop"
    }

    function statusOf(row) {
        if (row.verified) return "可信"
        if (row.category === "online") return "在线"
        if (row.category === "bound") return "已绑定"
        return "历史"
    }

    function sourceOf(row) {
        if (row.nameSource === "lan") return "内网发现"
        if (row.nameSource === "history") return "本地台账"
        if (row.category === "online") return "门户在线"
        if (row.category === "bound") return "门户绑定"
        return "门户"
    }

    function valueOr(row, key) {
        var value = String(row[key] || "").trim()
        return value.length > 0 ? value : "—"
    }

    function openDevice(row) {
        AppState.selectedDeviceMac = String(row.mac || "")
        root.navigationRequested("device-detail")
    }

    function refreshDevices() {
        if (!root.hasBackend) return
        if (app.portalDevices.authenticated)
            app.portalDevices.refreshDevices()
        else
            app.portalDevices.startSilentLogin()
        app.deviceMerge.refresh()
        toast.flash("正在刷新设备…")
    }

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "设备管理"
            subtitle: "统一查看校园门户、内网发现与本机台账中的设备。"

            Btn {
                label: "刷新设备"
                iconName: "refresh"
                variant: "primary"
                onClicked: root.refreshDevices()
            }
        }
    }

    Item { width: 1; height: 18 }

    // ==================== 汇总条 ====================
    Row {
        width: parent.width
        spacing: 16

        Repeater {
            model: [
                { label: "当前在线",   value: String(root.onlineCount),    unit: "台" },
                { label: "可信节点",   value: String(root.trustedCount),   unit: "台" },
                { label: "非可信设备", value: String(root.untrustedCount), unit: "台" },
                { label: "历史台账",   value: String(root.historyCount),   unit: "台" }
            ]

            delegate: Rectangle {
                width: (parent.width - 48) / 4
                height: 62
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Txt { text: modelData.label; size: Theme.textXs; tone: "muted" }

                    Row {
                        spacing: 3
                        Txt {
                            text: modelData.value
                            size: Theme.textLg
                            weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Txt {
                            text: modelData.unit
                            size: Theme.textXs
                            tone: "muted"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }
        }
    }

    Item { width: 1; height: 18 }

    // ==================== 工具栏 ====================
    Item {
        width: parent.width
        height: 34

        SegmentedTabs {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            items: ["全部设备", "历史台账", "非可信"]
            currentIndex: root.filterMode === "ledger" ? 1
                          : (root.filterMode === "untrusted" ? 2 : 0)
            onSelected: function (index) {
                root.filterMode = index === 0 ? "all"
                                : (index === 1 ? "ledger" : "untrusted")
            }
        }

        AppInput {
            id: searchInput
            anchors.right: exportBtn.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 260
            placeholderText: "搜索设备名称、IP 或 MAC"
        }

        Btn {
            id: exportBtn
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            label: "导出清单"
            onClicked: {
                if (!root.hasBackend) return
                var path = app.deviceMerge.exportJson()
                toast.flash(path.length > 0 ? "已导出到 " + path : "导出失败")
            }
        }
    }

    Item { width: 1; height: 14 }

    // ==================== 表格 ====================
    Rectangle {
        width: parent.width
        height: tableColumn.implicitHeight
        radius: Theme.radius
        color: Theme.surface
        border.width: 1
        border.color: Theme.line
        visible: root.visibleDevices.length > 0

        Column {
            id: tableColumn
            width: parent.width

            // ---- 表头 ----
            Item {
                width: parent.width
                height: 34

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.line
                }

                Row {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Txt { width: 250; text: "设备";     size: Theme.textXs; tone: "muted" }
                    Txt { width: 130; text: "IP 地址";  size: Theme.textXs; tone: "muted" }
                    Txt { width: 180; text: "MAC 地址"; size: Theme.textXs; tone: "muted" }
                    Txt { width: 100; text: "状态";     size: Theme.textXs; tone: "muted" }
                    Txt { width: 120; text: "在线时长"; size: Theme.textXs; tone: "muted" }
                    Txt { width: 110; text: "来源";     size: Theme.textXs; tone: "muted" }
                    Txt { text: "操作"; size: Theme.textXs; tone: "muted" }
                }
            }

            // ---- 数据行 ----
            Repeater {
                model: root.visibleDevices

                delegate: Item {
                    width: tableColumn.width
                    height: 56

                    Rectangle {
                        anchors.bottom: parent.bottom
                        x: 14
                        width: parent.width - 28
                        height: index === root.visibleDevices.length - 1 ? 0 : 1
                        color: Theme.rowLine
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: 9
                        color: rowHover.containsMouse ? Theme.rowHover : "transparent"
                        z: -1
                    }

                    MouseArea {
                        id: rowHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openDevice(modelData)
                    }

                    Row {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0

                        // 设备名 + 说明
                        Item {
                            width: 250
                            height: 34

                            Icon {
                                id: rowIcon
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                name: root.iconOf(modelData)
                                iconSize: 16
                                tint: Theme.muted
                            }

                            Column {
                                anchors.left: rowIcon.right
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Txt { text: root.nameOf(modelData); size: Theme.textSm; weight: Font.Medium }
                                Txt { text: root.detailOf(modelData); size: Theme.textXs; tone: "muted" }
                            }
                        }

                        Txt {
                            width: 130
                            text: root.valueOr(modelData, "ip")
                            size: Theme.textSm
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Txt {
                            width: 180
                            text: root.valueOr(modelData, "mac")
                            size: Theme.textSm
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Item {
                            width: 100
                            height: 18

                            Badge {
                                anchors.verticalCenter: parent.verticalCenter
                                label: root.statusOf(modelData)
                                variant: modelData.verified ? "success" : "neutral"
                            }
                        }
                        Txt {
                            width: 120
                            text: root.valueOr(modelData, "duration")
                            size: Theme.textSm
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Txt {
                            width: 110
                            text: root.sourceOf(modelData)
                            size: Theme.textSm
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        TextLink {
                            label: "查看详情 →"
                            anchors.verticalCenter: parent.verticalCenter
                            onClicked: root.openDevice(modelData)
                        }
                    }
                }
            }
        }
    }

    // ==================== 空状态 ====================
    EmptyState {
        width: parent.width
        height: 220
        visible: root.visibleDevices.length === 0
        iconName: "laptop"
        title: root.filterMode === "all" ? "这里还没有设备" : "没有符合条件的设备"
        detail: root.filterMode === "all"
                ? "门户设备需要单独登录后才能读取；内网发现到的节点会自动合并到这里。"
                : "换个筛选条件或清空搜索关键词再试。"
        actionLabel: "刷新设备"
        onActionClicked: root.refreshDevices()
    }

    Toast { id: toast }
}
