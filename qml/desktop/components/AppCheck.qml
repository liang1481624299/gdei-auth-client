import QtQuick
import QtQuick.Controls
import "../theme"

// AppCheck.qml — 复选框 / Checkbox.
// 对应 login.html 的 .check-label：24×24 命中区，标签在右。
CheckBox {
    id: root

    property string label: ""

    implicitHeight: 28
    implicitWidth: 24 + labelText.implicitWidth + 6
    padding: 0
    spacing: 6
    hoverEnabled: true

    font.family: Theme.fontFamily
    font.pixelSize: Theme.textSm

    text: ""

    indicator: Rectangle {
        width: 24
        height: 24
        anchors.verticalCenter: parent.verticalCenter
        radius: 4
        color: root.checked ? Theme.brand : Theme.surface
        border.width: root.checked ? 0 : 1
        border.color: Theme.lineStrong

        Icon {
            anchors.centerIn: parent
            name: "check"
            iconSize: 14
            tint: Theme.solidFg
            visible: root.checked
        }
    }

    contentItem: Row {
        spacing: 6

        Item { width: 24; height: 24 }

        Txt {
            id: labelText
            text: root.label
            size: Theme.textSm
            tone: "muted"
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
