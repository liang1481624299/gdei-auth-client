import QtQuick
import "../theme"

// Label.qml — 统一文本样式 / Consistent text.
// 所有文字走这个组件，保证字体族、字号阶梯与语义色一致。
Text {
    id: root

    property string tone: "text"        // text | muted | faint | success | brand | danger | warning | white
    property int size: Theme.textSm
    property int weight: Font.Normal
    property bool numeric: false

    font.family: Theme.fontFamily
    font.pixelSize: root.size
    font.weight: root.weight
    color: {
        switch (root.tone) {
        case "muted":   return Theme.muted
        case "faint":   return Theme.faint
        case "success": return Theme.success
        case "brand":   return Theme.brandHover
        case "danger":  return Theme.danger
        case "warning": return Theme.warning
        case "white":   return Theme.surface
        default:        return Theme.text
        }
    }
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
