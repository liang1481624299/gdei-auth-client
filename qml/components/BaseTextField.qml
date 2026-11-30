import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// BaseTextField —— HIG 表单输入框（规范 §9.5）。
// 标签在上、占位在框内、说明在下；44dp 高、10dp 圆角、field 填充 + 1px 描边，
// 聚焦时描边换主色并加 2dp 焦点环；错误态走危险色并在下方给出文字说明。
ColumnLayout {
    id: root
    Theme { id: th }

    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property string label: ""
    property string helperText: ""
    property bool password: false
    property bool readOnly: false
    property bool valid: true
    property int inputHeight: th.inputHeight
    property color accent: th.primary
    signal edited(string text)
    signal accepted()

    spacing: th.sp3
    Layout.fillWidth: true
    Layout.minimumWidth: 0

    QQC.Label {
        text: root.label
        visible: text.length > 0
        color: th.secondaryLabel
        font.pixelSize: th.fontFootnote
        font.weight: th.weightMedium
        Layout.fillWidth: true
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(root.inputHeight, th.touchTarget)
        radius: th.radiusControl
        color: th.field
        border.width: root.readOnly ? 0 : (field.activeFocus || !root.valid ? 2 : 1)
        border.color: !root.valid ? th.danger
                    : field.activeFocus ? root.accent : th.border
        Behavior on border.color { ColorAnimation { duration: th.durationFast } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: th.sp4
            anchors.rightMargin: th.sp2
            spacing: th.sp2

            QQC.TextField {
                id: field
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.fillHeight: true
                leftPadding: th.sp3
                rightPadding: th.sp3
                background: Item { }
                color: th.text
                placeholderTextColor: th.tertiaryLabel
                font.pixelSize: th.fontBody
                font.family: th.fontFamily
                selectByMouse: true
                readOnly: root.readOnly

                Accessible.role: Accessible.EditableText
                Accessible.name: root.label.length > 0 ? root.label : field.placeholderText
                echoMode: root.password ? (showPwdBtn.checked ? TextInput.Normal : TextInput.Password)
                                         : TextInput.Normal
                onTextEdited: root.edited(text)
                onAccepted: root.accepted()
            }

            QQC.Button {
                id: showPwdBtn
                visible: root.password
                implicitWidth: th.dp(40)
                implicitHeight: th.dp(40)
                padding: 0
                hoverEnabled: true
                checkable: true
                focusPolicy: Qt.NoFocus
                Accessible.role: Accessible.Button
                Accessible.name: checked ? (app.i18n.dictionary["action.hidePassword"] || "")
                                         : (app.i18n.dictionary["action.showPassword"] || "")

                contentItem: Icon {
                    name: showPwdBtn.checked ? "eye" : "eyeOff"
                    iconSize: th.dp(18)
                    tint: showPwdBtn.hovered ? th.text : th.secondaryLabel
                }
                background: Rectangle {
                    radius: th.radiusSmall
                    color: showPwdBtn.down ? th.controlPressed
                         : showPwdBtn.hovered ? th.controlHover : "transparent"
                }
            }
        }
    }

    QQC.Label {
        text: root.helperText
        visible: text.length > 0
        color: root.valid ? th.secondaryLabel : th.danger
        font.pixelSize: th.fontFootnote
        lineHeight: th.lineHeightBody
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }
}
