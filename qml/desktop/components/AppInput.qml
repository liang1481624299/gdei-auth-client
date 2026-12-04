import QtQuick
import QtQuick.Controls
import "../theme"

// AppInput.qml — 输入框 / Text field.
// 对应 app.css 的 .input：34 高、1px 描边、6 圆角、聚焦品牌蓝描边。
TextField {
    id: root

    implicitHeight: 34
    implicitWidth: 220
    leftPadding: 10
    rightPadding: 10
    topPadding: 6
    bottomPadding: 6
    selectByMouse: true

    font.family: Theme.fontFamily
    font.pixelSize: Theme.textSm
    color: root.enabled ? Theme.text : Theme.muted
    placeholderTextColor: Theme.faint
    selectionColor: Theme.brand
    selectedTextColor: Theme.solidFg

    background: Rectangle {
        radius: Theme.radiusSm
        color: root.enabled ? Theme.surface : Theme.surface2
        border.width: 1
        border.color: root.activeFocus ? Theme.brand
                                        : (root.hovered ? Theme.lineStrong : Theme.lineStrong)
        Behavior on border.color { ColorAnimation { duration: Theme.dur } }
    }
}
