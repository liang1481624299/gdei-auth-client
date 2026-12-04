import QtQuick
import QtQuick.Controls
import "../theme"

// Btn.qml — 桌面按钮 / Desktop button.
// 对应 app.css 的 .btn / .btn.primary / .btn.blue / .btn.danger / .btn.small。
AbstractButton {
    id: root

    property string label: ""
    property string iconName: ""
    property string variant: "default"   // default | primary | blue | danger
    property bool small: false
    // 标签字号覆盖；0 表示沿用默认（small 用 textXs，否则 textSm）。
    property int labelSize: 0

    implicitHeight: small ? 28 : 32
    // 由图标 + 文字的内在宽度直接算出，不读 contentItem 的实测尺寸，
    // 否则会与 Controls 对 contentItem 的布局形成 implicitWidth 绑定循环。
    implicitWidth: {
        var pad = root.small ? 18 : 24
        var gap = (root.iconName.length > 0 && root.label.length > 0) ? 7 : 0
        var iw = root.iconName.length > 0 ? (root.small ? 12 : 14) : 0
        return Math.max(60, labelTxt.implicitWidth + iw + gap + pad)
    }
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus

    background: Rectangle {
        radius: Theme.radiusCtl
        color: {
            if (root.variant === "primary")
                return (root.pressed || root.hovered) ? Theme.solidBtnHover : Theme.text
            if (root.variant === "blue")
                return root.hovered ? Theme.brandHover : Theme.brand
            if (root.variant === "danger")
                return root.hovered ? Theme.dangerSoft : Theme.surface
            return root.hovered ? Theme.surface2 : Theme.surface
        }
        border.width: 1
        border.color: {
            if (root.variant === "primary") return (root.pressed || root.hovered) ? Theme.solidBtnHover : Theme.text
            if (root.variant === "blue") return root.hovered ? Theme.brandHover : Theme.brand
            if (root.variant === "danger") return Theme.dangerBorder
            return root.hovered ? Theme.lineStrong : Theme.line
        }
        opacity: root.enabled ? 1 : 0.45
        scale: root.pressed ? 0.98 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.durFast } }
    }

    contentItem: Item {
        Row {
            anchors.centerIn: parent
            spacing: 7

            Icon {
                visible: root.iconName.length > 0
                name: root.iconName
                iconSize: root.small ? 12 : 14
                tint: {
                    if (root.variant === "primary" || root.variant === "blue")
                        return Theme.solidFg
                    if (root.variant === "danger") return Theme.danger
                    return Theme.text
                }
                anchors.verticalCenter: parent.verticalCenter
            }

            Txt {
                id: labelTxt
                text: root.label
                size: root.labelSize > 0 ? root.labelSize
                                         : (root.small ? Theme.textXs : Theme.textSm)
                color: {
                    if (root.variant === "primary" || root.variant === "blue")
                        return Theme.solidFg
                    if (root.variant === "danger") return Theme.danger
                    return Theme.text
                }
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
