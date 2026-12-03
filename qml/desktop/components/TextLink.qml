import QtQuick
import QtQuick.Controls
import "../theme"

// TextLink.qml — 文字链接 / Inline text link.
// 对应 app.css 的 .text-link：11px、灰、悬停品牌蓝、最小 24 高。
AbstractButton {
    id: root

    property string label: ""
    property string iconName: ""
    property color tint: Theme.muted
    property bool trailingIcon: false

    implicitHeight: 24
    implicitWidth: linkRow.implicitWidth + 4
    padding: 0
    hoverEnabled: true

    background: Rectangle { color: "transparent" }

    contentItem: Row {
        id: linkRow
        spacing: 3

        Icon {
            visible: !root.trailingIcon && root.iconName.length > 0
            name: root.iconName
            iconSize: 12
            tint: root.hovered ? Theme.brand : root.tint
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.label
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.fontFamily
            font.pixelSize: Theme.textXs
            color: root.hovered ? Theme.brand : root.tint
        }

        Icon {
            visible: root.trailingIcon && root.iconName.length > 0
            name: root.iconName
            iconSize: 12
            tint: root.hovered ? Theme.brand : root.tint
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
