import QtQuick
import QtQuick.Controls
import "../theme"

// CommandPalette.qml — 命令面板 / Command palette.
// 对应 components/command-palette.html：560 宽、置顶 12vh、分成「页面 / 操作」两组。
Popup {
    id: root

    property var pageItems: [
        { title: "控制台",   icon: "grid",     key: "Ctrl 1", screen: "home" },
        { title: "设备管理", icon: "laptop",   key: "Ctrl 2", screen: "devices" },
        { title: "内网发现", icon: "radar",    key: "Ctrl 3", screen: "discover" },
        { title: "网络诊断", icon: "activity", key: "Ctrl 4", screen: "diagnostics" },
        { title: "设置",     icon: "settings", key: "Ctrl ,", screen: "settings" }
    ]

    property var actionItems: [
        { title: "断开校园网",   icon: "power",    key: "Ctrl L",       screen: "home" },
        { title: "开始内网发现", icon: "radar",    key: "Ctrl D",       screen: "discover" },
        { title: "运行网络诊断", icon: "activity", key: "Ctrl R",       screen: "diagnostics" },
        { title: "查看系统日志", icon: "terminal", key: "Ctrl Shift L", screen: "logs" }
    ]

    signal screenChosen(string screen)

    parent: Overlay.overlay
    x: (parent.width - width) / 2
    y: parent.height * 0.12
    width: 560
    modal: true
    dim: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle { color: Theme.overlaySoft }

    background: Rectangle {
        radius: Theme.radiusLg
        color: Theme.surface
        border.width: 1
        border.color: Theme.line

        layer.enabled: true
    }

    contentItem: Column {
        width: parent.width

        // ---- 搜索行 / Search row ----
        Item {
            width: parent.width
            height: 52

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.line
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Icon { name: "search"; iconSize: 18; tint: Theme.muted; anchors.verticalCenter: parent.verticalCenter }

                TextInput {
                    id: filterInput
                    width: parent.width - 18 - 10 - 40
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.textMd
                    color: Theme.text
                    selectionColor: Theme.brand
                    selectedTextColor: Theme.solidFg

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "搜索页面或操作…"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.textMd
                        color: Theme.faint
                        visible: filterInput.text.length === 0
                    }
                }

                Rectangle {
                    width: escLabel.implicitWidth + 12
                    height: 20
                    radius: 4
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.line
                    anchors.verticalCenter: parent.verticalCenter

                    Txt {
                        id: escLabel
                        anchors.centerIn: parent
                        text: "Esc"
                        size: Theme.textXs
                        tone: "muted"
                    }
                }
            }
        }

        // ---- 结果 / Results ----
        Flickable {
            width: parent.width
            height: Math.min(contentColumn.implicitHeight + 12, 360)
            contentHeight: contentColumn.implicitHeight + 12
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: contentColumn
                x: 6
                y: 6
                width: parent.width - 12
                spacing: 0

                Txt {
                    text: "页面"
                    size: Theme.textXs
                    tone: "muted"
                    x: 10
                    width: contentColumn.width
                    height: 22
                }

                Repeater {
                    model: root.pageItems

                    delegate: CommandRow {
                        width: contentColumn.width
                        title: modelData.title
                        iconName: modelData.icon
                        shortcut: modelData.key
                        selected: index === 0
                        onClicked: root.screenChosen(modelData.screen)
                    }
                }

                Txt {
                    text: "操作"
                    size: Theme.textXs
                    tone: "muted"
                    x: 10
                    height: 26
                }

                Repeater {
                    model: root.actionItems

                    delegate: CommandRow {
                        width: contentColumn.width
                        title: modelData.title
                        iconName: modelData.icon
                        shortcut: modelData.key
                        onClicked: root.screenChosen(modelData.screen)
                    }
                }
            }
        }
    }

    onOpened: filterInput.forceActiveFocus()
}
