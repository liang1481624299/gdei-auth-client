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
        return AppState.userName
    }

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "下午好，" + root.displayName
            subtitle: "校园网与内网服务均运行正常，这里是今天的连接概况。"

            Btn {
                label: "刷新状态"
                iconName: "refresh"
                onClicked: toast.flash("状态已刷新，校园网连接正常")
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

                StatusPill { label: "校园网已连接"; anchors.verticalCenter: parent.verticalCenter }
                Txt {
                    text: "Portal 认证 · 教育网"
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
                        text: "外网访问已放行，自动保活正在运行。"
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
                        tint: Theme.success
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
                        Txt { text: AppState.onlineDuration; size: Theme.textSm; weight: Font.DemiBold }
                    }
                    Column {
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter
                        Txt { text: "本机地址"; size: Theme.textXs; tone: "muted" }
                        Txt { text: AppState.ipAddress; size: Theme.textSm; weight: Font.DemiBold }
                    }
                    Column {
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter
                        Txt { text: "当前延迟"; size: Theme.textXs; tone: "muted" }
                        Txt { text: AppState.latency; size: Theme.textSm; weight: Font.DemiBold }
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
                        text: "今日网络评分"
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
                        size: Theme.textDisplay
                        weight: Font.DemiBold
                    }
                    Txt {
                        anchors.left: scoreNumber.right
                        anchors.leftMargin: 6
                        anchors.bottom: scoreNumber.bottom
                        text: "/ 100"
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

                    Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: root.hasBackend ? app.networkScore.onlineDurationText : "—"; size: Theme.textXs; tone: "muted" }
                    Txt { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.hasBackend ? (app.networkScore.anomalyCount + " 次异常") : "—"; size: Theme.textXs; tone: "muted" }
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
                    count: "· 8 台"
                    linkLabel: "管理全部设备"
                    onLinkClicked: root.navigationRequested("devices")
                }

                Row {
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: 3

                        delegate: DeviceCard {
                            width: (parent.width - 24) / 3
                            title: AppState.devices[index].name
                            subtitle: AppState.devices[index].detail
                            ip: AppState.devices[index].ip
                            duration: AppState.devices[index].up
                            badgeText: index === 0 ? "当前设备" : "在线"
                            trusted: index === 0
                            iconName: AppState.devices[index].icon
                            onClicked: {
                                AppState.selectedDevice = index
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
                        text: "另有 5 台设备在线"
                        size: Theme.textXs
                        tone: "muted"
                    }

                    TextLink {
                        anchors.left: parent.left
                        anchors.leftMargin: 104
                        anchors.verticalCenter: parent.verticalCenter
                        label: "查看全部 →"
                        onClicked: root.navigationRequested("devices")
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
                        model: AppState.activities

                        delegate: ActivityRow {
                            width: activityColumn.width
                            title: modelData.title
                            detail: modelData.detail
                            time: modelData.time
                            tone: modelData.tone
                            iconName: modelData.icon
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
                        Txt { text: "仅在校内二层局域网运行"; size: Theme.textXs; tone: "muted" }
                    }

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: AppState.discoveryEnabled
                        onCheckedChanged: AppState.discoveryEnabled = checked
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
                                { value: "12",  label: "在线可信节点" },
                                { value: "3",   label: "最近新增" },
                                { value: "30s", label: "心跳间隔" }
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
                    Icon { name: "shield"; iconSize: 12; tint: Theme.success; anchors.verticalCenter: parent.verticalCenter }
                    Txt { text: "VPN 与隧道网段已自动隔离"; size: Theme.textXs; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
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
                        label: "校内 LAN"; variant: "blue"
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
                        Txt { text: "以太网 2"; size: Theme.textBase; weight: Font.DemiBold }
                        Txt { text: "Realtek PCIe 2.5GbE"; size: Theme.textXs; tone: "muted" }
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

                    InfoRow { width: parent.width; label: "IPv4 地址"; value: "10.16.24.108" }
                    InfoRow { width: parent.width; label: "默认网关"; value: "10.16.24.1" }
                    InfoRow { width: parent.width; label: "DNS"; value: "10.16.0.10" }
                    InfoRow { width: parent.width; label: "连接质量"; value: "优秀 · 94%"; valueColor: Theme.success }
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
            AppState.online = false
            toast.flash("已下线 · 演示原型")
        }
    }
}
