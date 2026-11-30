import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// BaseButton —— HIG 按钮（规范 §9.1）。
// primary: 主色实心 + 白字（每个视图最多一个）；secondary: 中性填充 + 主色文字
// （tinted）；ghost: 纯文字；danger: 危险实心；danger-ghost: 红字行内危险操作。
// 统一 44dp 高、10dp 圆角、15pt semibold；hover / pressed / disabled / busy 四态齐备，
// 只做颜色与轻微按压反馈，不缩放、不发光、不上浮。
QQC.Button {
    id: root
    Theme { id: th }

    property string type: "primary"
    property string leadingIcon: ""
    property string trailingIcon: ""
    property bool busy: false
    // 关闭后按钮置灰且不可点击，用于尚未实现的占位操作入口。
    property bool interactive: true
    // 占满父级宽度（表单主操作 / 弹窗按钮）。
    property bool fullWidth: false

    implicitWidth: Math.max(contentRow.implicitWidth + th.sp8 * 2, th.touchTarget)
    implicitHeight: Math.max(th.buttonHeight, th.touchTarget)
    Layout.fillWidth: root.fullWidth
    padding: 0
    hoverEnabled: true
    enabled: !busy && interactive
    focusPolicy: Qt.StrongFocus
    // 不可用态必须有可见差异（HIG：状态要能被看出来），但加载态不压暗。
    opacity: root.enabled || root.busy ? 1.0 : th.disabledOpacity

    Accessible.role: Accessible.Button
    Accessible.name: root.text

    readonly property bool isPrimary: type === "primary"
    readonly property bool isDanger:  type === "danger"
    readonly property bool isGhost:   type === "ghost"
    readonly property bool isDangerGhost: type === "danger-ghost"
    readonly property bool isSecondary: type === "secondary"

    readonly property color fillColor:
        isDanger ? (root.down ? th.pressed(th.danger) : root.hovered ? th.hovered(th.danger) : th.danger) :
        isPrimary ? (root.down ? th.primaryPressed : root.hovered ? th.primaryHover : th.primary) :
        isSecondary ? (root.down ? th.controlPressed : root.hovered ? th.secondaryBg : th.field) :
        isDangerGhost && root.hovered ? th.dangerFill :
        "transparent"

    readonly property color textColor:
        isDanger ? th.onSolid :
        isPrimary ? th.primaryForeground :
        isDangerGhost ? th.danger :
        isSecondary || isGhost ? th.primary :
        th.primary

    contentItem: Item {
        anchors.fill: parent

        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            spacing: th.sp2

            Icon {
                name: root.leadingIcon
                iconSize: th.dp(18)
                tint: root.busy ? "transparent" : root.textColor
                visible: name.length > 0
                Layout.alignment: Qt.AlignVCenter
            }
            QQC.Label {
                text: root.busy ? "" : root.text
                color: root.textColor
                font.pixelSize: th.fontCallout
                font.weight: th.weightSemibold
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
            Icon {
                name: root.trailingIcon
                iconSize: th.dp(18)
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
        color: root.fillColor
        border.width: root.isDangerGhost ? 1 : 0
        border.color: root.isDangerGhost ? th.fill(th.danger, 0.55) : "transparent"
        Behavior on color { ColorAnimation { duration: th.durationFast } }

        // 键盘焦点环：Tab 走到按钮上时可见，不改变填充与布局。
        Rectangle {
            anchors.fill: parent
            anchors.margins: -th.dp(3)
            radius: th.radiusControl + th.dp(3)
            color: "transparent"
            border.width: th.dp(2)
            border.color: th.focusRing
            visible: root.activeFocus && root.enabled
        }
    }
}
