import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// Banner —— 全局状态提示条（规范 §5.3：浮层/提示走状态色低透明底 + 同色图标）。
// Inline status banner: tinted fill of the status color, matching icon, 13pt message,
// optional text link and a 44dp close target.
Rectangle {
    id: root
    Theme { id: th }

    property string message: ""
    property color tint: th.primary
    property string iconName: "info"
    property string linkText: ""
    signal linkClicked()
    signal dismissed()

    color: th.fill(root.tint, th.isDark ? 0.16 : 0.10)
    radius: th.radiusCard
    border.width: 1
    border.color: th.fill(root.tint, th.isDark ? 0.32 : 0.22)
    Layout.fillWidth: true
    implicitHeight: contentRow.visible ? contentRow.implicitHeight + th.sp3 * 2 : 0
    Behavior on implicitHeight {
        NumberAnimation { duration: th.durationNormal; easing.type: Easing.InOutQuad }
    }

    RowLayout {
        id: contentRow
        anchors.fill: parent
        anchors.margins: th.sp3
        visible: root.message.length > 0
        spacing: th.sp4

        Icon {
            name: root.iconName
            iconSize: th.dp(18)
            tint: root.tint
            Layout.alignment: Qt.AlignTop | Qt.AlignVCenter
        }

        ColumnLayout {
            spacing: th.sp1
            Layout.fillWidth: true
            Layout.minimumWidth: 0

            QQC.Label {
                text: root.message
                color: th.text
                font.pixelSize: th.fontSubhead
                lineHeight: th.lineHeightBody
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }
            QQC.Label {
                visible: root.linkText.length > 0
                text: root.linkText
                color: root.tint
                font.pixelSize: th.fontFootnote
                font.weight: th.weightMedium
                Layout.fillWidth: true
                Layout.minimumWidth: 0

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.linkClicked()
                }
            }
        }

        QQC.Button {
            id: closeButton
            implicitWidth: th.touchTarget
            implicitHeight: th.touchTarget
            padding: 0
            hoverEnabled: true
            Layout.alignment: Qt.AlignTop
            Accessible.role: Accessible.Button
            Accessible.name: (app.i18n.dictionary["common.close"] || "")
            onClicked: root.dismissed()

            contentItem: Icon {
                name: "xmark"
                iconSize: th.dp(14)
                tint: closeButton.hovered ? th.text : th.secondaryLabel
            }
            background: Rectangle {
                radius: th.radiusSmall
                color: closeButton.down ? th.controlPressed
                     : closeButton.hovered ? th.controlHover : "transparent"
            }
        }
    }
}
