import QtQuick
import "../theme"
import "../state"
import "../components"

// DevicesPage.qml — 设备管理 / Device management.
// 对应 design/desktop/devices.html：汇总卡 + 分段筛选 + 设备表格。
AppShell {
    id: root

    current: "devices"
    pageTitle: "设备管理"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    property string pageState: "default"   // default | empty | ledger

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
                label: "查看空状态"
                onClicked: root.pageState = root.pageState === "empty" ? "default" : "empty"
            }
            Btn {
                label: "刷新设备"
                iconName: "refresh"
                variant: "primary"
                onClicked: toast.flash("设备列表已更新 · 8 台在线")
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
                { label: "当前在线",   value: "8",  unit: "台" },
                { label: "可信节点",   value: "6",  unit: "台" },
                { label: "非可信设备", value: "2",  unit: "台" },
                { label: "历史台账",   value: "24", unit: "台" }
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
            currentIndex: root.pageState === "ledger" ? 1 : (root.pageState === "empty" ? 2 : 0)
            onSelected: function (index) {
                root.pageState = index === 0 ? "default" : (index === 1 ? "ledger" : "empty")
            }
        }

        AppInput {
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
            onClicked: toast.flash("已导出设备清单 · 演示原型")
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
        visible: root.pageState !== "empty"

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
                model: AppState.devices

                delegate: Item {
                    width: tableColumn.width
                    height: 56

                    Rectangle {
                        anchors.bottom: parent.bottom
                        x: 14
                        width: parent.width - 28
                        height: index === AppState.devices.length - 1 ? 0 : 1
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
                        onClicked: {
                            AppState.selectedDevice = index
                            root.navigationRequested("device-detail")
                        }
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
                                name: modelData.icon
                                iconSize: 16
                                tint: Theme.muted
                            }

                            Column {
                                anchors.left: rowIcon.right
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Txt { text: modelData.name; size: Theme.textSm; weight: Font.Medium }
                                Txt { text: modelData.detail; size: Theme.textXs; tone: "muted" }
                            }
                        }

                        Txt {
                            width: 130
                            text: modelData.ip
                            size: Theme.textSm
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Txt {
                            width: 180
                            text: modelData.mac
                            size: Theme.textSm
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Item {
                            width: 100
                            height: 18

                            Badge {
                                anchors.verticalCenter: parent.verticalCenter
                                label: modelData.status
                                variant: modelData.trusted ? "success" : "neutral"
                            }
                        }
                        Txt {
                            width: 120
                            text: modelData.up
                            size: Theme.textSm
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Txt {
                            width: 110
                            text: modelData.source
                            size: Theme.textSm
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        TextLink {
                            label: "查看详情 →"
                            anchors.verticalCenter: parent.verticalCenter
                            onClicked: {
                                AppState.selectedDevice = index
                                root.navigationRequested("device-detail")
                            }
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
        visible: root.pageState === "empty"
        iconName: "laptop"
        title: "这里还没有设备"
        detail: "校园网认证成功后，门户设备与内网发现的节点会自动出现在这里。"
        actionLabel: "返回控制台"
        onActionClicked: root.navigationRequested("home")
    }

    Toast { id: toast }
}
