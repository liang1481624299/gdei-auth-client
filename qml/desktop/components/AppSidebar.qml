import QtQuick
import QtQuick.Layouts
import "../theme"

// AppSidebar.qml — 左侧主导航 / Left nav rail.
// 对应 components/app-sidebar.html：216 宽、浅灰底、品牌区 + 校园选择 + 两组导航 + 隐私说明 + 账户。
Item {
    id: root

    property string current: "home"   // home | devices | discover | account | diagnostics | logs | settings

    signal navigate(string screen)

    // ---- 身份 / Identity ----
    // 姓名与学号来自统一身份认证（CAS）登录后拉取的资料（app.cas.profile：
    // userName=姓名、userId=学号）；拿不到就退回真实登录账号，绝不写死。
    // 见 docs/CAS-PORTAL.md「合规红线」。
    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
    readonly property var profile: hasBackend ? app.cas.profile : ({})
    readonly property string accountId: hasBackend ? String(app.config.username || "") : ""
    readonly property string studentId: profile && profile["studentId"]
                                        ? String(profile["studentId"]).trim() : ""
    readonly property string displayName: {
        var n = profile && profile["name"] ? String(profile["name"]).trim() : ""
        return n.length > 0 ? n : root.accountId
    }
    readonly property string initial: displayName.length > 0 ? displayName.charAt(0) : "·"

    implicitWidth: Theme.railWidth
    width: Theme.railWidth
    height: parent ? parent.height : 800

    function go(screen) { root.navigate(screen) }

    // 背景与右分隔线
    Rectangle {
        anchors.fill: parent
        color: Theme.railBg
    }
    Rectangle {
        anchors.right: parent.right
        width: 1
        height: parent.height
        color: Theme.line
    }

    Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 12
        anchors.rightMargin: 12

        // ---- 品牌 / Brand：高度 48 + 44 = 92，padding 0 10 ----
        Item {
            width: parent.width
            height: Theme.brandHeight

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Image {
                    source: Qt.resolvedUrl("../assets/app.png")
                    width: 34
                    height: 34
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    spacing: 3
                    anchors.verticalCenter: parent.verticalCenter

                    Txt {
                        text: "GDEI Connect"
                        size: Theme.textMd
                        weight: Font.DemiBold
                    }
                    Txt {
                        text: "校园网连接助手"
                        size: Theme.textXs
                        tone: "muted"
                    }
                }
            }
        }

        // ---- 校园选择 / Campus picker：36 高，下边距 22 ----
        Rectangle {
            width: parent.width
            height: 36
            radius: Theme.radiusSm
            color: Theme.railField
            border.width: 1
            border.color: Theme.line

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Rectangle {
                    width: 6; height: 6; radius: 3
                    color: Theme.success
                    anchors.verticalCenter: parent.verticalCenter
                }

                Txt {
                    text: "广东第二师范学院"
                    size: Theme.textSm
                    anchors.verticalCenter: parent.verticalCenter
                }

                Item { width: 1; height: 1; Layout.fillWidth: true }

                Icon {
                    name: "chevronRight"
                    iconSize: 13
                    tint: Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        Item { width: 1; height: 22 }

        // ---- 工作空间 / Workspace ----
        Item {
            width: parent.width
            height: 23

            Txt {
                anchors.left: parent.left
                anchors.leftMargin: 12
                text: "工作空间"
                size: Theme.textXs
                tone: "faint"
                font.letterSpacing: 0.88
            }
        }

        Column {
            width: parent.width
            spacing: 3

            NavItem {
                width: parent.width
                iconName: "grid"; label: "控制台"; active: root.current === "home"
                onActivated: root.go("home")
            }
            NavItem {
                width: parent.width
                iconName: "laptop"; label: "设备管理"
                // 计数来自真实门户在线设备，不再写死演示值。
                counter: {
                    if (typeof app === "undefined" || app === null) return ""
                    var count = app.deviceMerge.onlineDevices.length
                    return count > 0 ? String(count) : ""
                }
                active: root.current === "devices"
                onActivated: root.go("devices")
            }
            NavItem {
                width: parent.width
                iconName: "radar"; label: "内网发现"
                active: root.current === "discover"
                onActivated: root.go("discover")
            }
            NavItem {
                width: parent.width
                iconName: "user"; label: "账户与资料"
                active: root.current === "account"
                onActivated: root.go("account")
            }
        }

        Item { width: 1; height: 24 }

        // ---- 系统 / System ----
        Item {
            width: parent.width
            height: 23

            Txt {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "系统"
                size: Theme.textXs
                tone: "faint"
            }
        }

        Column {
            width: parent.width
            spacing: 3

            NavItem {
                width: parent.width
                iconName: "activity"; label: "网络诊断"
                active: root.current === "diagnostics"
                onActivated: root.go("diagnostics")
            }
            NavItem {
                width: parent.width
                iconName: "terminal"; label: "日志与事件"
                active: root.current === "logs"
                onActivated: root.go("logs")
            }
            NavItem {
                width: parent.width
                iconName: "settings"; label: "设置"
                active: root.current === "settings"
                onActivated: root.go("settings")
            }
        }
    }

    // ---- 隐私说明 / Privacy note：窗口高于 820 才显示 ----
    Rectangle {
        id: note
        visible: root.height > 820
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: accountBar.top
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.bottomMargin: 16
        height: noteColumn.implicitHeight + 24
        radius: Theme.radiusSm
        color: Theme.surface
        border.width: 1
        border.color: Theme.line

        Column {
            id: noteColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 5

            Row {
                spacing: 6
                Icon { name: "shield"; iconSize: 14; tint: Theme.success }
                Txt { text: "隐私与安全"; size: Theme.textXs; weight: Font.DemiBold }
            }

            Text {
                width: parent.width
                text: "发现仅限校内二层局域网，账号凭据不会发送给其他节点。"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.textXs
                color: Theme.muted
                lineHeight: 1.6
                wrapMode: Text.WordWrap
            }
        }
    }

    // ---- 账户 / Account：padding 13 8，上边框 ----
    Item {
        id: accountBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 57

        Rectangle {
            anchors.top: parent.top
            width: parent.width
            height: 1
            color: Theme.line
        }

        Rectangle {
            id: avatarCircle
            anchors.left: parent.left
            anchors.leftMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            width: 31; height: 31; radius: 15.5
            color: Theme.avatarBg

            Txt {
                anchors.centerIn: parent
                text: root.initial
                size: Theme.textSm
                weight: Font.DemiBold
                color: Theme.avatarText
            }
        }

        Column {
            anchors.left: avatarCircle.right
            anchors.leftMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Txt {
                text: root.displayName.length > 0 ? root.displayName : "未登录"
                size: Theme.textSm
                weight: Font.DemiBold
            }
            Txt {
                text: root.studentId.length > 0 ? root.studentId
                                                : (root.accountId.length > 0 ? root.accountId : "点击登录")
                size: Theme.textXs
                tone: "muted"
            }
        }

        IconBtn {
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            iconName: "settings"
            iconSize: 18
            onClicked: root.go("settings")
        }
    }
}
