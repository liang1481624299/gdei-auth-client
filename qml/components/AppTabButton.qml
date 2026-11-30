import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// AppTabButton —— HIG 底部标签项：图标在上、标签在下，选中态用主色。
// Bottom tab item: icon above a 11pt label, tinted when selected. 命中区由整栏承担。
QQC.Button {
    id: control
    Theme { id: th }

    property string iconName: ""
    property bool selected: false
    property bool showBadge: false

    readonly property color foregroundColor: selected ? th.primary
                                             : !enabled ? th.disabledText
                                             : th.secondaryLabel

    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    font.pixelSize: th.fontCaption
    font.weight: selected ? th.weightSemibold : th.weightRegular
    opacity: enabled ? 1 : th.disabledOpacity

    Accessible.role: Accessible.Button
    Accessible.name: control.text
    Accessible.checked: control.selected

    contentItem: ColumnLayout {
        spacing: th.sp1
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.alignment: Qt.AlignCenter

        Item {
            id: iconSlot
            Layout.preferredWidth: th.dp(26)
            Layout.preferredHeight: th.dp(24)
            Layout.alignment: Qt.AlignHCenter

            Icon {
                id: icon
                anchors.centerIn: parent
                name: control.iconName
                iconSize: th.dp(22)
                tint: control.foregroundColor
                Behavior on tint { ColorAnimation { duration: th.durationFast } }
            }

            UnreadBadge {
                visible: control.showBadge
                anchors.left: iconSlot.right
                anchors.leftMargin: -th.dp(10)
                anchors.top: iconSlot.top
                anchors.topMargin: -th.dp(1)
            }
        }

        QQC.Label {
            text: control.text
            color: control.foregroundColor
            font: control.font
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            Behavior on color { ColorAnimation { duration: th.durationFast } }
        }
    }

    background: Rectangle {
        color: control.down ? th.controlPressed
             : control.hovered ? th.controlHover
             : "transparent"
        radius: 0
        Behavior on color { ColorAnimation { duration: th.durationFast } }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: th.dp(2)
            radius: height / 2
            color: th.focusRing
            visible: control.activeFocus
        }
    }
}
