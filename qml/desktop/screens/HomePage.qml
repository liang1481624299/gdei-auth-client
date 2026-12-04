import QtQuick
import "../theme"
import "../state"
import "../components"

// HomePage.qml — 控制台 / Dashboard.
// 对应 design/desktop/home.html。
AppShell {
    id: root

    current: "home"
    pageTitle: "控制台"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    // 问候用真实姓名（统一身份认证资料）；没有则退回登录账号，不显示假名。
    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
    readonly property string displayName: {
        if (root.hasBackend) {
            var n = app.cas.profile && app.cas.profile["name"]
                    ? String(app.cas.profile["name"]).trim() : ""
            if (n.length > 0)
                return n
            var a = String(app.config.username || "")
            return a.length > 0 ? a : "同学"
        }
        return "同学"
    }

    // ---- 真实数据快照（全部来自 C++ 控制器，无演示值） ----
    readonly property var onlineDevices: root.hasBackend ? app.deviceMerge.onlineDevices : []
    readonly property int onlineDeviceTotal: root.onlineDevices.length
    readonly property var recentEvents: {
        if (!root.hasBackend) return []
        var count = app.eventModel.count
        return app.eventModel.recent(4)
    }
    // 在线时长每秒刷新；onlineSinceMs 为本次在线会话的真实起点。
    property double clockTick: 0

    Timer {
        interval: 1000
        repeat: true
        running: root.hasBackend && app.auth.online
        onTriggered: root.clockTick = Date.now()
    }

    function durationText() {
        var tick = root.clockTick
        if (!root.hasBackend || !app.auth.online || app.auth.onlineSinceMs <= 0)
            return "—"
        var seconds = Math.max(0, Math.floor((Date.now() - app.auth.onlineSinceMs) / 1000))
        var hours = Math.floor(seconds / 3600)
        var minutes = Math.floor((seconds % 3600) / 60)
        var secs = seconds % 60
        return (hours < 10 ? "0" : "") + hours + ":"
             + (minutes < 10 ? "0" : "") + minutes + ":"
             + (secs < 10 ? "0" : "") + secs
    }

    function localized(key) {
        if (!key) return ""
        var text = root.hasBackend ? app.i18n.text(key) : key
        return text && text.length > 0 ? text : key
    }

    // 问候语跟随本机时钟，不写死“下午好”；tick 仅用于让绑定随 clockTick 刷新。
    function greetingText(tick) {
        var hour = new Date().getHours()
        if (hour < 5) return "夜深了"
        if (hour < 9) return "早上好"
        if (hour < 12) return "上午好"
        if (hour < 14) return "中午好"
        if (hour < 18) return "下午好"
        return "晚上好"
    }

    // i18n 文案里的 %1..%n 由事件参数按序填充（事件参数均非敏感）。
    function fillArguments(text, args) {
        if (!args || !text) return text
        var values = []
        for (var key in args)
            values.push(args[key])
        for (var i = 0; i < values.length; ++i)
            text = text.replace("%" + (i + 1), String(values[i]))
        return text
    }

    function eventTitle(event) {
        return root.localized(event.titleKey)
    }

    function eventDetail(event) {
        return root.fillArguments(root.localized(event.messageKey), event.arguments)
    }

    function eventTime(event) {
        var date = new Date(event.timestamp)
        return isNaN(date.getTime()) ? "" : Qt.formatTime(date, "HH:mm")
    }

    function eventTone(event) {
        if (event.level >= 2) return "gray"
        if (event.source === "network") return "green"
        if (event.source === "keepalive" || event.source === "device") return "blue"
        return "gray"
    }

    function eventIcon(event) {
        if (event.source === "network") return "wifi"
        if (event.source === "keepalive") return "shield"
        if (event.source === "device") return "laptop"
        if (event.source === "config") return "gear"
        return "power"
    }

    function deviceName(device) {
        var name = String(device.name || "").trim()
        if (name.length > 0) return name
        name = String(device.deviceType || "").trim()
        return name.length > 0 ? name : "未知设备"
    }

    function deviceSubtitle(device) {
        var parts = []
        var os = String(device.peerOs || device.os || "").trim()
        var vendor = String(device.vendor || "").trim()
        if (os.length > 0) parts.push(os)
        if (vendor.length > 0 && vendor !== os) parts.push(vendor)
        if (parts.length === 0) {
            var type = String(device.deviceType || "").trim()
            if (type.length > 0) parts.push(type)
        }
        return parts.length > 0 ? parts.join(" · ") : "门户在线设备"
    }

    function deviceIcon(device) {
        var text = String(device.deviceType || "") + String(device.peerOs || "")
                 + String(device.os || "")
        return /iPhone|iPad|iOS|Android|手机|移动/i.test(text) ? "phone" : "laptop"
    }

    function isCurrentDevice(device) {
        if (!root.hasBackend) return false
        var mac = String(device.mac || "").toUpperCase()
        var local = String(app.network.localMac || "").toUpperCase()
        return mac.length > 0 && local.length > 0 && mac === local
    }

    function primaryNicName() {
        if (!root.hasBackend) return "—"
        var human = String(app.network.interfaceHumanName || "").trim()
        var kernel = String(app.network.interfaceName || "").trim()
        if (human.length > 0) return human
        return kernel.length > 0 ? kernel : "—"
    }

    function primaryNicDetail() {
        if (!root.hasBackend) return "—"
        var human = String(app.network.interfaceHumanName || "").trim()
        var kernel = String(app.network.interfaceName || "").trim()
        if (kernel.length > 0 && human.length > 0 && kernel !== human)
            return kernel
        return app.network.routeBound ? "校园网出口已绑定" : "默认出站网卡"
    }

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            // 依赖 clockTick，跨过整点后问候语也会刷新。
            title: root.greetingText(root.clockTick) + "，" + root.displayName
            subtitle: root.hasBackend && app.auth.online
                      ? "校园网已连接，这里是本次连接的真实概况。"
                      : "当前未连接校园网，登录后恢复外网访问。"

            Btn {
                label: "刷新状态"
                iconName: "refresh"
                onClicked: {
                    if (root.hasBackend) {
                        app.network.refresh()
                        app.auth.refreshStatus()
                    }
                    toast.flash("正在刷新状态…")
                }
            }
            Btn {
                label: "下线"
                iconName: "power"
                variant: "primary"
                onClicked: signOutDialog.open()
            }
        }
    }

    Item { width: 1; height: 22 }

    // ==================== 英雄区：连接 + 评分 ====================
    Row {
        width: parent.width
        spacing: 16

        // ---- 连接卡 / Connection hero ----
        Rectangle {
            id: heroCard
            width: Math.round((parent.width - 16) * 0.62)
            height: 208
            radius: Theme.radius
            color: Theme.surface
            border.width: 1
            border.color: Theme.line
            clip: true

            // 右上角同心圆装饰
            Rectangle {
                x: parent.width - 168
                y: -58
                width: 210
                height: 210
                radius: 105
                color: "transparent"
                border.width: 1
                border.color: Theme.heroRing
            }

            Row {
                id: heroTop
                x: 24
                y: 22
                spacing: 9

                StatusPill {
                    label: root.hasBackend && app.auth.online ? "校园网已连接" : "校园网未连接"
                    variant: root.hasBackend && app.auth.online ? "success" : "danger"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Txt {
                    text: "Portal 认证 · 校园网"
                    size: Theme.textXs
                    tone: "muted"
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Item {
                id: heroMiddle
                x: 24
                width: parent.width - 48
                y: heroTop.y + heroTop.height + 14
                height: 66

                Column {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Txt {
                        text: "放心连接，专注你的校园时光"
                        size: Theme.textXl
                        weight: Font.DemiBold
                    }
                    Txt {
                        text: root.hasBackend && app.auth.online
                              ? (app.auth.keepAliveRunning
                                 ? "外网访问已放行，自动保活正在运行。"
                                 : "外网访问已放行，自动保活未启动。")
                              : "登录统一身份认证后恢复校园网连接。"
                        size: Theme.textSm
                        tone: "muted"
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 62
                    height: 62
                    radius: 31
                    color: Theme.heroSignalBg

                    Icon {
                        anchors.centerIn: parent
                        name: "wifi"
                        iconSize: 28
                        tint: root.hasBackend && app.auth.online ? Theme.success : Theme.muted
                    }
                }
            }

            Item {
                id: heroBottom
                x: 24
                width: parent.width - 48
                height: 34
                y: parent.height - height - 20

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 24

                    Column {
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter
                        Txt { text: "在线时长"; size: Theme.textXs; tone: "muted" }
                        Txt { text: root.durationText(); size: Theme.textSm; weight: Font.DemiBold }
                    }
                    Column {
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter
                        Txt { text: "本机地址"; size: Theme.textXs; tone: "muted" }
                        Txt {
                            text: root.hasBackend && app.network.sourceIp.length > 0
                                  ? app.network.sourceIp : "—"
                            size: Theme.textSm
                            weight: Font.DemiBold
                        }
                    }
                    Column {
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter
                        Txt { text: "当前延迟"; size: Theme.textXs; tone: "muted" }
                        Txt {
                            text: root.hasBackend && app.auth.latencyMs > 0
                                  ? app.auth.latencyMs + " ms" : "—"
                            size: Theme.textSm
                            weight: Font.DemiBold
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Btn { label: "连接详情"; onClicked: root.navigationRequested("diagnostics") }
                    Btn {
                        label: "发现设备"
                        iconName: "radar"
                        variant: "blue"
                        onClicked: root.navigationRequested("discover")
                    }
                }
            }
        }

        // ---- 评分卡 / Score card ----
        // 数值全部来自 app.networkScore（方案 A：可用性/延迟/丢包/抖动）。
        // 无后端（独立 QML 预览）时显示占位符，绝不回落到假分数。
        Rectangle {
            id: scoreCard
            width: parent.width - heroCard.width - 16
            height: 208
            radius: Theme.radius
            color: Theme.surface
            border.width: 1
            border.color: Theme.line

            readonly property int filledSegments: root.hasBackend
                ? Math.max(0, Math.min(12, Math.round(app.networkScore.score / 100 * 12))) : 0
            readonly property string gradeTone: root.hasBackend ? app.networkScore.tone : "muted"
            readonly property color gradeFg: gradeTone === "success" ? Theme.success
                : gradeTone === "warning" ? Theme.warning
                : gradeTone === "danger" ? Theme.danger : Theme.muted
            readonly property color gradeBg: gradeTone === "success" ? Theme.successSoft
                : gradeTone === "warning" ? Theme.warningSoft
                : gradeTone === "danger" ? Theme.dangerSoft : Theme.surface2

            Column {
                x: 20
                y: 20
                width: parent.width - 40
                spacing: 0

                Item {
                    width: parent.width
                    height: 20

                    Txt {
                        text: "网络评分"
                        size: Theme.textBase
                        weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Icon {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        name: "activity"; iconSize: 16; tint: Theme.muted
                    }
                }

                Item { width: 1; height: 8 }

                Item {
                    width: parent.width
                    height: 40

                    Txt {
                        id: scoreNumber
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        text: root.hasBackend ? String(app.networkScore.score) : "—"
                        size: Theme.textXl
                        weight: Font.DemiBold
                    }
                    Txt {
                        anchors.left: scoreNumber.right
                        anchors.leftMargin: 6
                        anchors.bottom: scoreNumber.bottom
                        text: root.hasBackend ? "/ 100" : "暂无评分数据"
                        size: Theme.textXs
                        tone: "muted"
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: scoreNumber.bottom
                        width: gradeText.implicitWidth + 14
                        height: 20
                        radius: 5
                        color: scoreCard.gradeBg

                        Txt {
                            id: gradeText
                            anchors.centerIn: parent
                            text: root.hasBackend ? app.networkScore.grade : "—"
                            size: Theme.textXs
                            color: scoreCard.gradeFg
                        }
                    }
                }

                Item { width: 1; height: 12 }

                Item {
                    width: parent.width
                    height: 5

                    Row {
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: 12
                            delegate: Rectangle {
                                width: (parent.width - 44) / 12
                                height: 5
                                radius: 2.5
                                color: index < scoreCard.filledSegments ? Theme.scoreBar : Theme.surface3
                            }
                        }
                    }
                }

                Item { width: 1; height: 8 }

                Item {
                    width: parent.width
                    height: 16

                    Txt {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.hasBackend
                              ? app.networkScore.onlineDurationText
                              : "本次连接 " + root.durationText()
                        size: Theme.textXs
                        tone: "muted"
                    }
                    Txt {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.hasBackend
                              ? app.networkScore.anomalyCount + " 次异常"
                              : "0 次探测异常"
                        size: Theme.textXs
                        tone: "muted"
                    }
                }
            }
        }
    }

    Item { width: 1; height: 22 }

    // ==================== 主体两栏 ====================
    Row {
        width: parent.width
        spacing: 16

        // ---- 左栏 ----
        Column {
            width: Math.round((parent.width - 16) * 0.62)
            spacing: 16

            // 在线设备
            Column {
                width: parent.width
                spacing: 11

                SectionHead {
                    width: parent.width
                    title: "我的在线设备"
                    count: "· " + root.onlineDeviceTotal + " 台"
                    linkLabel: "管理全部设备"
                    onLinkClicked: root.navigationRequested("devices")
                }

                Row {
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: Math.min(3, root.onlineDeviceTotal)

                        delegate: DeviceCard {
                            width: (parent.width - 24) / 3
                            title: root.deviceName(root.onlineDevices[index])
                            subtitle: root.deviceSubtitle(root.onlineDevices[index])
                            ip: root.onlineDevices[index].ip.length > 0
                                ? root.onlineDevices[index].ip
                                : root.onlineDevices[index].mac
                            duration: root.onlineDevices[index].duration.length > 0
                                      ? root.onlineDevices[index].duration : "—"
                            badgeText: root.isCurrentDevice(root.onlineDevices[index])
                                       ? "当前设备" : "在线"
                            trusted: root.isCurrentDevice(root.onlineDevices[index])
                            iconName: root.deviceIcon(root.onlineDevices[index])
                            onClicked: {
                                AppState.selectedDevice = index
                                AppState.selectedDeviceMac = String(root.onlineDevices[index].mac || "")
                                root.navigationRequested("device-detail")
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: 24

                    Txt {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.onlineDeviceTotal > 3
                        text: "另有 " + (root.onlineDeviceTotal - 3) + " 台设备在线"
                        size: Theme.textXs
                        tone: "muted"
                    }
                    Txt {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.onlineDeviceTotal === 0
                        text: "门户暂未返回在线设备"
                        size: Theme.textXs
                        tone: "muted"
                    }

                    TextLink {
                        anchors.left: parent.left
                        anchors.leftMargin: 104
                        anchors.verticalCenter: parent.verticalCenter
                        label: "查看全部 →"
                        visible: root.onlineDeviceTotal > 3
                        onClicked: root.navigationRequested("devices")
                    }
                    TextLink {
                        anchors.left: parent.left
                        anchors.leftMargin: 120
                        anchors.verticalCenter: parent.verticalCenter
                        label: "刷新 →"
                        visible: root.onlineDeviceTotal === 0
                        onClicked: app.portalDevices.refreshDevices()
                    }
                }
            }

            // 最近动态
            Rectangle {
                width: parent.width
                height: activityColumn.implicitHeight
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: activityColumn
                    width: parent.width

                    Item {
                        width: parent.width
                        height: 46

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: Theme.line
                        }

                        Txt {
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            text: "最近动态"
                            size: Theme.textBase
                            weight: Font.DemiBold
                        }

                        TextLink {
                            anchors.right: parent.right
                            anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            label: "全部记录 →"
                            onClicked: root.navigationRequested("logs")
                        }
                    }

                    Repeater {
                        model: root.recentEvents.length > 0
                               ? root.recentEvents
                               : [{ titleKey: "", messageKey: "",
                                    timestamp: 0, level: 0, source: "empty",
                                    arguments: {} }]

                        delegate: ActivityRow {
                            width: activityColumn.width
                            title: modelData.source === "empty"
                                   ? "暂无动态" : root.eventTitle(modelData)
                            detail: modelData.source === "empty"
                                    ? "登录、保活与内网发现事件会实时显示在这里"
                                    : root.eventDetail(modelData)
                            time: modelData.source === "empty" ? "" : root.eventTime(modelData)
                            tone: modelData.source === "empty" ? "gray" : root.eventTone(modelData)
                            iconName: modelData.source === "empty"
                                      ? "shield" : root.eventIcon(modelData)
                        }
                    }
                }
            }
        }

        // ---- 右栏 ----
        Column {
            width: parent.width - Math.round((parent.width - 16) * 0.62) - 16
            spacing: 16

            // 内网发现
            Rectangle {
                width: parent.width
                height: 152
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Item {
                    id: discoveryHead
                    x: 18
                    y: 18
                    width: parent.width - 36
                    height: 34

                    Rectangle {
                        width: 34; height: 34; radius: 9
                        color: Theme.brandSoft
                        Icon { anchors.centerIn: parent; name: "radar"; iconSize: 18; tint: Theme.brand }
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 44
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Txt { text: "内网发现"; size: Theme.textSm; weight: Font.DemiBold }
                        Txt {
                            text: root.hasBackend && app.lanDiscovery.running
                                  ? "发现服务运行中 · 仅校内二层局域网"
                                  : "发现服务未运行"
                            size: Theme.textXs
                            tone: "muted"
                        }
                    }

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: root.hasBackend && app.lanDiscovery.running
                        autoToggle: false
                        onUserClicked: {
                            if (root.hasBackend)
                                app.lanDiscovery.toggle()
                        }
                    }
                }

                Item {
                    id: discoveryStats
                    x: 18
                    width: parent.width - 36
                    y: discoveryHead.y + discoveryHead.height + 17
                    height: 34

                    Row {
                        width: parent.width

                        Repeater {
                            model: [
                                { value: String(root.hasBackend ? app.lanDiscovery.totalCount : 0),
                                  label: "在线节点" },
                                { value: String(root.hasBackend ? app.lanDiscovery.trustedCount : 0),
                                  label: "可信节点" },
                                { value: (root.hasBackend ? app.lanDiscovery.heartbeatIntervalSec : 0) + "s",
                                  label: "心跳间隔" }
                            ]

                            delegate: Column {
                                width: discoveryStats.width / 3
                                spacing: 1
                                Txt { text: modelData.value; size: Theme.textLg; weight: Font.DemiBold }
                                Txt { text: modelData.label; size: Theme.textXs; tone: "muted" }
                            }
                        }
                    }
                }

                Row {
                    x: 18
                    y: parent.height - 32
                    spacing: 5
                    Icon {
                        name: "shield"
                        iconSize: 12
                        tint: root.hasBackend && app.lanDiscovery.running
                              ? Theme.success : Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Txt {
                        text: root.hasBackend && app.lanDiscovery.running
                              ? "VPN 与隧道网段已自动隔离"
                              : "启动后发现节点会实时出现在这里"
                        size: Theme.textXs
                        tone: "muted"
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // 正在使用的网络
            Rectangle {
                width: parent.width
                height: 272
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Item {
                    id: nicHead
                    x: 18
                    y: 18
                    width: parent.width - 36
                    height: 18

                    Txt {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "正在使用的网络"
                        size: Theme.textSm
                        weight: Font.DemiBold
                    }
                    Badge {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: root.hasBackend && app.network.routeBound
                               ? "校园网出口" : "默认出站网卡"
                        variant: root.hasBackend && app.network.routeBound
                                 ? "blue" : "neutral"
                    }
                }

                Row {
                    id: nicBody
                    x: 18
                    y: nicHead.y + nicHead.height + 16
                    spacing: 12

                    Rectangle {
                        width: 42; height: 42; radius: 10
                        color: Theme.surface2
                        Icon { anchors.centerIn: parent; name: "ethernet"; iconSize: 21; tint: Theme.deviceIconText }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Txt {
                            text: root.primaryNicName()
                            size: Theme.textBase
                            weight: Font.DemiBold
                        }
                        Txt {
                            text: root.primaryNicDetail()
                            size: Theme.textXs
                            tone: "muted"
                        }
                    }
                }

                Column {
                    id: nicRows
                    x: 18
                    width: parent.width - 36
                    y: nicBody.y + nicBody.height + 15
                    spacing: 8

                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 4 }

                    InfoRow {
                        width: parent.width
                        label: "IPv4 地址"
                        value: root.hasBackend && app.network.sourceIp.length > 0
                               ? app.network.sourceIp : "—"
                    }
                    InfoRow {
                        width: parent.width
                        label: "默认网关"
                        value: root.hasBackend && app.network.gateway.length > 0
                               ? app.network.gateway : "—"
                    }
                    InfoRow {
                        width: parent.width
                        label: "DNS"
                        value: root.hasBackend && app.network.dns.length > 0
                               ? app.network.dns : "—"
                    }
                    InfoRow {
                        width: parent.width
                        label: "连接质量"
                        value: "—"
                        valueColor: Theme.muted
                    }
                }

                Btn {
                    x: 18
                    y: parent.height - 47
                    width: parent.width - 36
                    label: "运行网络诊断"
                    onClicked: root.navigationRequested("diagnostics")
                }
            }
        }
    }

    Toast { id: toast }

    AppConfirm {
        id: signOutDialog
                title: "确认断开校园网？"
        message: "断开后将停止自动保活，本机外网访问可能受限。已发现的内网节点会保留在本机台账中，重新上线后可再次连接。"
        confirmText: "确认下线"
        onConfirmed: {
            if (root.hasBackend)
                app.session.logout()
            toast.flash("正在断开校园网…")
        }
    }
}
