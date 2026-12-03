import QtQuick
import "../theme"
import "../state"
import "../components"

// DiscoverPage.qml — 内网发现 / LAN discovery.
// 对应 design/desktop/discover.html：已发现节点列表 + 发现与可见性设置 + 右侧服务信息。
AppShell {
    id: root

    current: "discover"
    pageTitle: "内网发现"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "内网发现"
            subtitle: "发现同一校园二层局域网内已认证的客户端节点。"

            Btn {
                label: "重新扫描"
                iconName: "refresh"
                onClicked: toast.flash("正在重新扫描 · 演示原型")
            }
            Btn {
                label: "开始发现"
                iconName: "radar"
                variant: "primary"
                onClicked: toast.flash("发现状态已更新 · 演示原型")
            }
        }
    }

    Item { width: 1; height: 22 }

    Row {
        width: parent.width
        spacing: 16

        // ---- 左栏 ----
        Column {
            width: parent.width - 326
            spacing: 16

            // 已发现节点
            Rectangle {
                width: parent.width
                height: nodesColumn.implicitHeight
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: nodesColumn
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

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Txt { text: "已发现节点"; size: Theme.textBase; weight: Font.DemiBold }
                            Txt { text: "· 12"; size: Theme.textXs; tone: "muted" }
                        }

                        SegmentedTabs {
                            anchors.right: parent.right
                            anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            items: ["全部", "可信", "非可信"]
                            currentIndex: 0
                            implicitHeight: 30
                            height: 30
                            onSelected: function (index) {
                                toast.flash(index === 0 ? "显示全部节点 · 12 个"
                                         : index === 1 ? "已筛选可信节点 · 10 个"
                                                       : "已筛选非可信节点 · 2 个")
                            }
                        }
                    }

                    Repeater {
                        model: AppState.nodes

                        delegate: Item {
                            width: nodesColumn.width
                            height: 62

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: index === AppState.nodes.length - 1 ? 0 : 1
                                color: Theme.line
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: nodeHover.containsMouse ? Theme.rowHover : "transparent"
                                z: -1
                            }

                            MouseArea {
                                id: nodeHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    AppState.selectedDevice = 2
                                    root.navigationRequested("device-detail")
                                }
                            }

                            Rectangle {
                                id: nodeIcon
                                x: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 34
                                height: 34
                                radius: 9
                                color: modelData.trusted ? Theme.brandSoft : Theme.surface2

                                Icon {
                                    anchors.centerIn: parent
                                    name: modelData.icon
                                    iconSize: 18
                                    tint: modelData.trusted ? Theme.brand : Theme.muted
                                }
                            }

                            Column {
                                anchors.left: nodeIcon.right
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Txt { text: modelData.name; size: Theme.textSm; weight: Font.Medium }
                                Txt { text: modelData.detail; size: Theme.textXs; tone: "muted" }
                            }

                            Column {
                                anchors.right: signalBars.left
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Txt {
                                    anchors.right: parent.right
                                    text: modelData.ip
                                    size: Theme.textXs
                                    weight: Font.Medium
                                }
                                Txt {
                                    anchors.right: parent.right
                                    text: modelData.note
                                    size: Theme.textXs
                                    tone: "muted"
                                }
                            }

                            Row {
                                id: signalBars
                                anchors.right: nodeBadge.left
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3

                                Repeater {
                                    model: 4

                                    delegate: Rectangle {
                                        required property int index
                                        width: 4
                                        height: 5 + index * 6
                                        radius: 2
                                        anchors.bottom: parent.bottom
                                        color: index < modelData.bars ? Theme.success : Theme.lineStrong
                                    }
                                }
                            }

                            Badge {
                                id: nodeBadge
                                anchors.right: detailLink.left
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                label: modelData.trusted ? "可信" : "非可信"
                                variant: modelData.trusted ? "success" : "neutral"
                            }

                            TextLink {
                                id: detailLink
                                anchors.right: parent.right
                                anchors.rightMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                label: "详情 →"
                                onClicked: {
                                    AppState.selectedDevice = 2
                                    root.navigationRequested("device-detail")
                                }
                            }
                        }
                    }
                }
            }

            // 发现与可见性
            SettingsCard {
                width: parent.width
                title: "发现与可见性"
                subtitle: "所有权限仅在本机生效，不会向其他节点发送账号信息。"

                SettingRow {
                    width: parent.width
                    title: "启用内网发现"
                    detail: "上线后自动广播心跳，并接收同网段节点的心跳。"

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: AppState.discoveryEnabled
                        onCheckedChanged: AppState.discoveryEnabled = checked
                    }
                }

                SettingRow {
                    width: parent.width
                    title: "我的设备可见"
                    detail: "让同账号的其他设备识别并找到本机。"

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: AppState.visibleToMyDevices
                        onCheckedChanged: AppState.visibleToMyDevices = checked
                    }
                }

                SettingRow {
                    width: parent.width
                    title: "同班同学可见"
                    detail: "双向权限均允许时，互相显示为可信节点。"

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: AppState.visibleToClass
                        onCheckedChanged: AppState.visibleToClass = checked
                    }
                }

                SettingRow {
                    width: parent.width
                    title: "全校内网可见"
                    detail: "允许所有已认证客户端发现本机。"
                    last: true

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: AppState.visibleToCampus
                        onCheckedChanged: AppState.visibleToCampus = checked
                    }
                }
            }
        }

        // ---- 右栏 ----
        Column {
            width: 310
            spacing: 16

            Rectangle {
                width: parent.width
                height: serviceColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: serviceColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 24

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "发现服务"; size: Theme.textSm; weight: Font.DemiBold }
                        StatusPill { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; label: "运行中" }
                    }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow { width: parent.width; label: "已运行";     value: "3 小时 42 分" }
                        InfoRow { width: parent.width; label: "心跳间隔";   value: "30 秒" }
                        InfoRow { width: parent.width; label: "离线清理";   value: "90 秒" }
                        InfoRow { width: parent.width; label: "可信节点";   value: "10 个" }
                        InfoRow { width: parent.width; label: "非可信节点"; value: "2 个" }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: boundaryColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: boundaryColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 18

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "网络边界"; size: Theme.textSm; weight: Font.DemiBold }
                        Badge { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; label: "校内 LAN"; variant: "blue" }
                    }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow { width: parent.width; label: "当前网卡";     value: "以太网 2" }
                        InfoRow { width: parent.width; label: "本地子网";     value: "10.16.24.0/24" }
                        InfoRow { width: parent.width; label: "VPN / 隧道";   value: "已隔离"; valueColor: Theme.success }
                        InfoRow { width: parent.width; label: "公网发现";     value: "已禁用" }
                    }

                    Item { width: 1; height: 14 }

                    Txt {
                        width: parent.width
                        text: "客户端不扫描全网段，仅对已发现的主机进行少量固定端口探测。"
                        size: Theme.textXs
                        tone: "muted"
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    Toast { id: toast }
}
