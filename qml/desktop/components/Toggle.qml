import QtQuick
import "../theme"

// Toggle.qml — 开关 / Switch.
// 对应 app.css 的 .switch：40×24，开态品牌蓝。
Item {
    id: root

    property bool checked: false
    property bool interactive: true
    // 绑定外部真实状态时置 false：点击只发 userClicked，由调用方更新状态。
    // Set false when checked is bound to real state; clicks only emit userClicked.
    property bool autoToggle: true

    signal userClicked()

    implicitWidth: 40
    implicitHeight: 24

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.brand : Theme.trackOff
        Behavior on color { ColorAnimation { duration: Theme.dur } }

        Rectangle {
            id: knob
            width: 18
            height: 18
            radius: 9
            y: 3
            x: root.checked ? parent.width - width - 3 : 3
            color: Theme.switchKnob
            border.width: 0

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "#00000000"
                border.width: 1
                border.color: Theme.knobBorder
            }

            Behavior on x { NumberAnimation { duration: Theme.dur; easing.type: Easing.OutBack } }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.autoToggle)
                root.checked = !root.checked
            root.userClicked()
        }
    }
}
