import QtQuick
import QtQuick.Controls
import "../theme"

// Toast.qml — 轻提示 / Toast.
// 对应 app.css 的 .toast：右下角、白底、绿色对勾，1.8 秒后自动消失。
Popup {
    id: root

    property string message: ""

    parent: Overlay.overlay
    x: parent.width - width - 24
    y: parent.height - height - 44
    width: toastRow.implicitWidth + 28
    height: 38
    padding: 0
    modal: false
    dim: false
    closePolicy: Popup.NoAutoClose

    Timer {
        id: hideTimer
        interval: 1800
        onTriggered: root.close()
    }

    function flash(text) {
        root.message = text
        root.open()
        hideTimer.restart()
    }

    background: Rectangle {
        radius: 8
        color: Theme.surface
        border.width: 1
        border.color: Theme.line
    }

    contentItem: Row {
        id: toastRow
        anchors.centerIn: parent
        spacing: 8

        Icon { name: "check"; iconSize: 16; tint: Theme.success; anchors.verticalCenter: parent.verticalCenter }

        Txt {
            text: root.message
            size: Theme.textSm
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
