import QtQuick
import QtQuick.Controls as QQC
import "../theme"
import "."

// BaseBadge —— 状态徽章（规范 §5.1：颜色之外必须有文字，颜色不是唯一载体）。
// Pill badge: low-alpha tint fill, same-hue text, 11pt semibold; no border so it reads
// as a status pill rather than another button.
Rectangle {
    id: root
    Theme { id: th }

    property string text: ""
    property string iconName: ""
    property color tint: th.secondaryLabel
    property color fillColor: th.fill(root.tint, th.isDark ? 0.18 : 0.12)
    property int pixelSize: th.fontCaption

    implicitWidth: row.implicitWidth + th.sp4 * 2
    implicitHeight: th.dp(22)
    radius: th.radiusPill
    color: root.fillColor

    Behavior on color { ColorAnimation { duration: th.duration } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: th.sp1

        Icon {
            name: root.iconName
            iconSize: th.dp(11)
            tint: root.tint
            visible: name.length > 0
            anchors.verticalCenter: parent.verticalCenter
        }
        QQC.Label {
            text: root.text
            color: root.tint
            font.pixelSize: root.pixelSize
            font.weight: th.weightSemibold
            verticalAlignment: Text.AlignVCenter
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
