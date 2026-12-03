import QtQuick
import "../theme"
import "../state"
import "../components"

// DeviceDetailPage.qml — 设备详情 / Device detail.
// 对应 design/desktop/device-detail.html。
AppShell {
    id: root

    current: "devices"
    pageTitle: "设备详情"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    readonly property var device: AppState.devices[Math.min(AppState.selectedDevice, AppState.devices.length - 1)]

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
                    name: root.device.icon
                    iconSize: 17
                    tint: Theme.brand
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Txt { text: root.device.name; size: Theme.textXl; weight: Font.DemiBold }
                Txt {
                    text: "当前设备 · Windows 11 专业版 · 以太网 2"
                    size: Theme.textSm
                    tone: "muted"
                }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            StatusPill { label: "在线"; anchors.verticalCenter: parent.verticalCenter }
            Btn {
                label: "编辑名称"
                onClicked: toast.flash("已进入名称编辑 · 演示原型")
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
            width: parent.width - 316
            spacing: 16

            SettingsCard {
                width: parent.width
                title: "设备信息"
                subtitle: "门户与内网发现合并后的设备档案。"

                SettingRow {
                    width: parent.width
                title: "IPv4 地址"
                    detail: "当前校园网地址"
                    AppInput { anchors.fill: parent; text: "10.16.24.108"; readOnly: true }
                }

                SettingRow {
                    width: parent.width
                title: "MAC 地址"
                    detail: "物理网卡硬件地址"
                    AppInput { anchors.fill: parent; text: "D8:BB:C1:4A:2E:07"; readOnly: true }
                }

                SettingRow {
                    width: parent.width
                title: "默认网关"
                    detail: "校园网出口网关"
                    AppInput { anchors.fill: parent; text: "10.16.24.1"; readOnly: true }
                }

                SettingRow {
                    width: parent.width
                title: "在线时长"
                    detail: "本次校园网认证持续时间"
                    last: true
                    AppInput { anchors.fill: parent; text: "3 小时 42 分"; readOnly: true }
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
                    detail: "调用学校门户踢线，不影响本机台账与其他设备。"

                    Btn {
                        label: "断开校园网"
                        variant: "danger"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: kickDialog.open()
                    }
                }

                SettingRow {
                    width: parent.width
                title: "删除本机名称记录"
                    detail: "仅清除本地保存的名称，不会修改学校门户。"
                    last: true

                    Btn {
                        label: "删除记录"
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
                        Badge { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; label: "已核实" }
                    }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow { width: parent.width; label: "身份来源"; value: "校园 Portal" }
                        InfoRow { width: parent.width; label: "节点类型"; value: "本机客户端" }
                        InfoRow { width: parent.width; label: "账号"; value: "2024051042" }
                        InfoRow { width: parent.width; label: "最近心跳"; value: "刚刚" }
                    }
                }
            }

            // 最近活动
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

                    Txt { text: "最近活动"; size: Theme.textSm; weight: Font.DemiBold; height: 18 }

                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        Repeater {
                            model: [
                                { time: "13:42", label: "认证成功" },
                                { time: "13:40", label: "发现新节点" },
                                { time: "13:30", label: "保活正常" },
                                { time: "12:58", label: "更新名称" }
                            ]

                            delegate: Item {
                                width: parent.width
                                height: 17

                                Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: modelData.time; size: Theme.textXs; tone: "muted" }
                                Txt { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: modelData.label; size: Theme.textXs; weight: Font.Medium }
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
        id: kickDialog
                title: "断开 " + root.device.name + "？"
        message: "此设备会立即失去校园网外网访问，需要重新认证。本地保存的记录不会删除。"
        confirmText: "确认断开"
        destructive: true
        onConfirmed: toast.flash("已提交校园网断开请求 · 演示原型")
    }

    AppConfirm {
        id: deleteDialog
                title: "删除设备名称记录？"
        message: "下次发现该设备时，将重新显示为未知设备。此操作不会断开它的校园网连接。"
        confirmText: "确认删除"
        onConfirmed: toast.flash("已删除本机名称记录 · 演示原型")
    }
}
