import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// BaseComboBox —— HIG 下拉选择（规范 §9.5）。
// 与输入框同轮廓：field 填充 + 1px 描边，44dp 高；箭头用 chevronDown，
// 与页面跳转 chevronRight 严格区分（UI-DESIGN-SPEC §6）。
ColumnLayout {
    id: root
    Theme { id: th }

    property alias model: combo.model
    property alias currentIndex: combo.currentIndex
    property alias currentText: combo.displayText
    property string label: ""
    property string helperText: ""
    property bool enabled: true
    signal activated(int index)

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

    QQC.ComboBox {
        id: combo
        Layout.fillWidth: true
        implicitHeight: Math.max(th.inputHeight, th.touchTarget)
        enabled: root.enabled
        font.family: th.fontFamily
        font.pixelSize: th.fontBody

        Accessible.role: Accessible.ComboBox
        Accessible.name: root.label.length > 0 ? root.label : combo.displayText
        leftPadding: th.sp4
        rightPadding: th.sp4

        // 自动识别模型文本字段：对象取 name/text，字符串取自身。
        textRole: {
            var m = model
            if (!m || m.length === 0) return ""
            var e = m[0]
            if (typeof e === "object" && e !== null) {
                if (e.name !== undefined) return "name"
                if (e.text !== undefined) return "text"
            }
            return ""
        }

        onActivated: function(index) { root.activated(index) }

        contentItem: RowLayout {
            spacing: th.sp4
            QQC.Label {
                text: combo.displayText
                color: combo.enabled ? th.text : th.tertiaryLabel
                font.pixelSize: th.fontBody
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }
            Icon {
                name: "chevronDown"
                iconSize: th.dp(15)
                tint: combo.enabled ? th.secondaryLabel : th.tertiaryLabel
                rotation: combo.popup.visible ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: th.duration } }
            }
        }

        background: Rectangle {
            radius: th.radiusControl
            color: th.field
            border.width: combo.activeFocus || combo.popup.visible ? 2 : 1
            border.color: combo.activeFocus || combo.popup.visible ? th.primary : th.border
            Behavior on border.color { ColorAnimation { duration: th.durationFast } }
        }

        indicator: Item { }

        popup: QQC.Popup {
            y: combo.height + th.sp2
            width: combo.width
            implicitHeight: Math.min(contentColumn.implicitHeight + th.sp4 * 2, th.dp(300))
            padding: th.sp2
            background: Rectangle {
                radius: th.radiusCard
                color: th.card
                border.width: 1
                border.color: th.border
            }
            contentItem: ColumnLayout {
                id: contentColumn
                spacing: th.sp1
                Repeater {
                    model: combo.popup.visible ? combo.count : 0
                    delegate: Rectangle {
                        required property int index
                        Layout.fillWidth: true
                        implicitHeight: th.dp(40)
                        radius: th.radiusSmall
                        color: combo.currentIndex === index ? th.primaryFill
                              : hoverHandler.hovered ? th.controlHover : "transparent"
                        HoverHandler { id: hoverHandler }
                        QQC.Label {
                            anchors.fill: parent
                            anchors.leftMargin: th.sp3
                            anchors.rightMargin: th.sp3
                            verticalAlignment: Text.AlignVCenter
                            text: combo.textAt(index)
                            color: combo.currentIndex === index ? th.primary : th.text
                            font.pixelSize: th.fontBody
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { combo.currentIndex = index; combo.popup.close() }
                        }
                    }
                }
            }
        }
    }

    QQC.Label {
        text: root.helperText
        visible: text.length > 0
        color: th.secondaryLabel
        font.pixelSize: th.fontFootnote
        lineHeight: th.lineHeightBody
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }
}
