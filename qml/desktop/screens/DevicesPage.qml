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
    readonly property bool portalAuthenticated: root.hasBackend && app.portalDevices.authenticated
    readonly property bool portalBusy: root.hasBackend && app.portalDevices.busy
    readonly property bool portalSilent: root.hasBackend && app.portalDevices.silentActive
    readonly property bool portalNeedsManual: root.hasBackend && app.portalDevices.needsManual
    readonly property string portalMessage: root.hasBackend ? app.portalDevices.lastMessage : ""
    // 后台握手进行中：只展示骨架，不下“没有设备”的结论。
    readonly property bool portalPending: root.hasBackend && !root.portalAuthenticated
                                          && (root.portalSilent || root.portalBusy)
    readonly property bool portalUnavailable: root.hasBackend && !root.portalAuthenticated
                                              && !root.portalPending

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
        else if (app.portalDevices.needsManual) {
            if (!app.portalDevices.captchaImage && !app.portalDevices.busy)
                app.portalDevices.fetchCaptcha()
        } else {
            app.portalDevices.startSilentLogin()
            if (!app.portalDevices.captchaImage && !app.portalDevices.busy)
                app.portalDevices.fetchCaptcha()
        }
        app.deviceMerge.refresh()
        toast.flash("正在刷新设备…")
    }

    function submitPortalCode() {
        if (!root.hasBackend)
            return
        var code = portalCodeInput.text.trim()
        if (code.length === 0) {
            toast.flash("请输入验证码")
            portalCodeInput.forceActiveFocus()
            return
        }
        app.portalDevices.loginWithCode(code)
    }

    Component.onCompleted: {
        // 进入设备页即尝试连接 8080 自助门户；失败后卡片会给出验证码兜底。
        if (root.hasBackend && !app.portalDevices.authenticated)
            app.portalDevices.startSilentLogin()
    }

    Connections {
        target: root.hasBackend ? app.portalDevices : null

        function onNeedsManualChanged() {
            if (app.portalDevices.needsManual
                    && app.portalDevices.captchaImage.length === 0
                    && !app.portalDevices.busy)
                app.portalDevices.fetchCaptcha()
        }

        function onAuthenticatedChanged() {
            if (app.portalDevices.authenticated) {
                portalCodeInput.text = ""
                app.deviceMerge.refresh()
                toast.flash("设备门户已连接")
            }
        }

        function onLoginFinished(ok, message) {
            if (ok) {
                portalCodeInput.text = ""
            } else if (message.length > 0) {
                toast.flash(message)
            }
        }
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

    // ==================== 设备门户登录 ====================
    // 8080 自助门户与 CAS / 校园网认证是两套独立会话；未连接时在这里静默尝试，
    // OCR 不可用则展示验证码登录，不阻塞内网发现与本机台账。
    Rectangle {
        width: parent.width
        height: portalColumn.implicitHeight + 32
        radius: Theme.radius
        color: Theme.surface
        border.width: 1
        border.color: Theme.line
        visible: root.hasBackend && !root.portalAuthenticated

        Column {
            id: portalColumn
            x: 18
            y: 16
            width: parent.width - 36
            spacing: 10

            Item {
                width: parent.width
                height: 24

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Icon {
                        name: "shield"
                        iconSize: 16
                        tint: Theme.brand
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Txt {
                        text: "设备门户"
                        size: Theme.textSm
                        weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    StatusPill {
                        label: root.portalSilent || root.portalBusy ? "连接中"
                             : root.portalNeedsManual ? "需要验证码" : "未连接"
                        variant: root.portalSilent || root.portalBusy ? "neutral"
                               : root.portalNeedsManual ? "warning" : "neutral"
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Btn {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: root.portalSilent || root.portalBusy ? "正在连接…" : "重试"
                    enabled: !root.portalSilent && !root.portalBusy
                    onClicked: root.refreshDevices()
                }
            }

            Txt {
                width: parent.width
                text: root.portalSilent
                      ? "正在后台连接自助门户，尝试自动识别验证码…"
                      : root.portalNeedsManual
                        ? "请输入验证码完成门户登录；内网发现与本机台账不受影响。"
                        : "尚未连接自助门户，登录后可读取该账号的在线、绑定与历史终端。"
                size: Theme.textXs
                tone: "muted"
                wrapMode: Text.WordWrap
            }

            Row {
                width: parent.width
                spacing: 10
                visible: root.portalNeedsManual && !root.portalSilent

                Rectangle {
                    width: 132
                    height: 44
                    radius: Theme.radiusSm
                    color: Theme.surface2
                    border.width: 1
                    border.color: Theme.line

                    Image {
                        anchors.fill: parent
                        anchors.margins: 3
                        source: root.hasBackend ? app.portalDevices.captchaImage : ""
                        fillMode: Image.PreserveAspectFit
                        cache: false
                    }

                    Txt {
                        anchors.centerIn: parent
                        visible: !root.hasBackend || app.portalDevices.captchaImage.length === 0
                        text: root.portalBusy ? "加载中…" : "无验证码"
                        size: Theme.textXs
                        tone: "muted"
                    }
                }

                AppInput {
                    id: portalCodeInput
                    width: 140
                    anchors.verticalCenter: parent.verticalCenter
                    placeholderText: "验证码"
                    enabled: !root.portalBusy
                    Keys.onReturnPressed: root.submitPortalCode()
                }

                Btn {
                    label: "登录"
                    variant: "primary"
                    anchors.verticalCenter: parent.verticalCenter
                    enabled: !root.portalBusy
                    onClicked: root.submitPortalCode()
                }

                Btn {
                    label: "换一张"
                    anchors.verticalCenter: parent.verticalCenter
                    enabled: !root.portalBusy
                    onClicked: app.portalDevices.fetchCaptcha()
                }
            }

            Txt {
                width: parent.width
                text: root.portalMessage
                size: Theme.textXs
                tone: "danger"
                wrapMode: Text.WordWrap
                visible: root.portalMessage.length > 0
            }
        }
    }

    Item { width: 1; height: root.hasBackend && !root.portalAuthenticated ? 14 : 0 }

    // ==================== 门户握手骨架 ====================
    Rectangle {
        width: parent.width
        height: 190
        radius: Theme.radius
        color: Theme.surface
        border.width: 1
        border.color: Theme.line
        visible: root.portalPending && root.visibleDevices.length === 0

        Column {
            x: 18
            y: 18
            width: parent.width - 36
            spacing: 12

            Txt {
                text: "正在连接设备门户…"
                size: Theme.textSm
                weight: Font.Medium
            }
            Txt {
                width: parent.width
                text: "正在后台读取该账号的在线、绑定与历史终端。"
                size: Theme.textXs
                tone: "muted"
            }

            Repeater {
                model: 3

                delegate: Rectangle {
                    width: parent.width
                    height: 32
                    radius: Theme.radiusSm
                    color: Theme.surface2
                }
            }
        }
    }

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
        visible: root.visibleDevices.length === 0 && !root.portalPending
        iconName: root.filterMode !== "all" ? "laptop"
                  : root.portalUnavailable ? "shield" : "laptop"
        title: root.filterMode !== "all" ? "没有符合条件的设备"
               : root.portalUnavailable ? "设备门户尚未连接" : "这里还没有设备"
        detail: root.filterMode !== "all"
                ? "换个筛选条件或清空搜索关键词再试。"
                : root.portalUnavailable
                  ? "完成上方验证码登录后，这里会显示该账号的在线、绑定与历史终端；内网发现的节点也会自动合并。"
                  : "内网发现到的节点会自动合并到这里；门户暂未返回该账号的设备。"
        actionLabel: root.portalUnavailable ? "重新连接" : "刷新设备"
        onActionClicked: root.refreshDevices()
    }

    Toast { id: toast }
}
