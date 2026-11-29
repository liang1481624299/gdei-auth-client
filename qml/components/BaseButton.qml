import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// BaseButton —— 三级权重按钮 / three-weight button（规范 4.4）。
// primary: 填充主色深色字；secondary: 透明 + 细轮廓；danger: 填充红；ghost: 纯文字（弹层取消）。
// hover 仅轻微变暗，禁止缩放 / 发光 / 上浮。
QQC.Button {
    id: root
    Theme { id: th }

    property string type: "primary"
    property string leadingIcon: ""
    property string trailingIcon: ""
    property bool busy: false
    // 关闭后按钮置灰且不可点击，用于尚未实现的占位操作入口。
    property bool interactive: true

    implicitWidth: Math.max(contentRow.implicitWidth + th.sp8 * 2, th.touchTarget)
    // 点击区抬到 HIG 的 44pt 下限（桌面缩放下也保持可点）。
    // Hit area raised to the 44pt HIG minimum.
    implicitHeight: Math.max(th.buttonHeight, th.touchTarget)
    padding: 0
    hoverEnabled: true
    enabled: !busy && interactive
    // 不可用态必须有可见差异（HIG：状态要能被看出来），但加载态不压暗。
    // Disabled state must be visibly distinct; busy keeps full opacity.
    opacity: root.enabled || root.busy ? 1.0 : 0.45

    Accessible.role: Accessible.Button
    Accessible.name: root.text

    readonly property bool isPrimary: type === "primary"
    readonly property bool isDanger:  type === "danger"
    readonly property bool isGhost:   type === "ghost"
    readonly property bool isDangerGhost: type === "danger-ghost"
    readonly property bool isSecondary: type === "secondary" || type === "ghost"

    readonly property color fillColor:
        isDanger ? (root.hovered ? th.pressed(th.danger) : th.danger) :
        isPrimary ? (root.hovered ? th.primaryHover : th.primary) :
        "transparent"
    readonly property color textColor:
        isDanger ? th.onSolid :
        isDangerGhost ? th.danger :
        isPrimary ? th.primaryForeground :
        root.hovered ? th.text : th.secondaryLabel

    contentItem: Item {
        anchors.fill: parent

        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            spacing: th.sp3
            Icon {
                name: root.leadingIcon
                iconSize: th.dp(16)
                tint: root.busy ? "transparent" : root.textColor
                visible: name.length > 0
                Layout.alignment: Qt.AlignVCenter
            }
            QQC.Label {
                text: root.busy ? "" : root.text
                color: root.textColor
                font.pixelSize: th.fontBody
                font.weight: th.weightSemibold
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
            Icon {
                name: root.trailingIcon
                iconSize: th.dp(16)
                tint: root.textColor
                visible: name.length > 0
                Layout.alignment: Qt.AlignVCenter
            }
            Rectangle {
                visible: root.busy
                Layout.preferredWidth: th.dp(14)
                Layout.preferredHeight: th.dp(14)
                radius: th.dp(7)
                color: root.textColor
                Layout.alignment: Qt.AlignVCenter
                // 呼吸加载点：opacity 由 value source 动画驱动，初始区间写进各帧 from/to，
                // 不在属性级重复绑定 opacity，避免 duplicate-property-binding。
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.3; to: 1.0; duration: 600 }
                    NumberAnimation { from: 1.0; to: 0.3; duration: 600 }
                }
            }
        }
    }

    background: Rectangle {
        radius: th.radiusControl
        color: root.isDangerGhost
               ? (root.hovered ? th.dangerFill : "transparent")
               : root.fillColor
        border.width: ((root.isSecondary && !root.isGhost) || root.isDangerGhost) ? 1 : 0
        border.color: root.isDangerGhost ? th.danger
                     : root.hovered ? th.primary : th.border
        Behavior on color { ColorAnimation { duration: th.duration } }
        Behavior on border.color { ColorAnimation { duration: th.duration } }

        // 键盘焦点环：Tab 走到按钮上时可见，不改变填充与布局。
        // Keyboard focus ring, visible without altering fill or layout.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -th.dp(3)
            radius: th.radiusControl + th.dp(3)
            color: "transparent"
            border.width: th.dp(2)
            border.color: th.focusRing
            visible: root.activeFocus && root.enabled
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: th.durationFast } }
        }
    }
}
