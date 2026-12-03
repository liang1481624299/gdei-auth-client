import QtQuick
import QtQuick.Controls
import "../theme"

// IconBtn.qml — 图标按钮 / Icon-only button.
// 对应 app.css 的 .icon-btn：28×28，悬停浅底。
AbstractButton {
    id: root

    property string iconName: ""
    property real iconSize: 18
    property bool showDot: false

    implicitWidth: 28
    implicitHeight: 28
    padding: 0
    hoverEnabled: true

    background: Rectangle {
        radius: Theme.radiusSm
        color: root.hovered ? Theme.surface2 : "transparent"
        scale: root.pressed ? 0.94 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.durFast } }

        Rectangle {
            visible: root.showDot
            width: 5; height: 5; radius: 2.5
            color: Theme.brand
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.top: parent.top
            anchors.topMargin: 3
            border.width: 1
            border.color: Theme.surface
        }
    }

    contentItem: Icon {
        name: root.iconName
        iconSize: root.iconSize
        tint: root.hovered ? Theme.text : Theme.muted
    }
}
