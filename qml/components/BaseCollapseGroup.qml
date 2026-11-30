import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// BaseCollapseGroup —— HIG 折叠分组（规范 §9.4：技术细节默认折叠）。
// 单个分组卡片：52dp 标题行 + 展开箭头，展开后显示内容；默认收起。
ColumnLayout {
    id: root
    Theme { id: th }

    property string title: ""
    property bool expanded: false
    property Component headerRight: null     // 标题行右侧控件（可选）
    property bool showBorder: true

    default property alias content: body.data

    Layout.fillWidth: true
    spacing: 0

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: th.rowHeight
        color: root.showBorder && root.expanded ? th.card : "transparent"
        border.width: root.showBorder ? 1 : 0
        border.color: th.isDark ? "#2C2C2E" : th.border
        topLeftRadius: th.radiusCard
        topRightRadius: th.radiusCard
        bottomLeftRadius: root.expanded ? 0 : th.radiusCard
        bottomRightRadius: root.expanded ? 0 : th.radiusCard

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: th.rowPaddingH
            anchors.rightMargin: th.sp4
            spacing: th.sp4

            QQC.Label {
                text: root.title
                color: th.text
                font.pixelSize: th.fontBody
                font.weight: th.weightMedium
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }

            Loader {
                sourceComponent: root.headerRight
                Layout.alignment: Qt.AlignVCenter
            }

            Item {
                implicitWidth: th.touchTarget
                implicitHeight: th.touchTarget
                Layout.alignment: Qt.AlignVCenter

                Icon {
                    anchors.centerIn: parent
                    name: "chevronDown"
                    iconSize: th.dp(16)
                    tint: th.secondaryLabel
                    rotation: root.expanded ? 180 : 0
                    Behavior on rotation { NumberAnimation { duration: th.duration } }
                }
            }
        }

        TapHandler { onTapped: root.expanded = !root.expanded }
    }

    Rectangle {
        id: bodyRect
        Layout.fillWidth: true
        clip: true
        color: root.showBorder ? th.card : "transparent"
        border.width: root.showBorder ? 1 : 0
        border.color: th.isDark ? "#2C2C2E" : th.border
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: th.radiusCard
        bottomRightRadius: th.radiusCard
        Layout.preferredHeight: root.expanded
                               ? Math.min(bodyCol.implicitHeight + th.sp4 * 2, 4096) + th.dp(1)
                               : 0
        opacity: root.expanded ? 1 : 0
        Behavior on Layout.preferredHeight { NumberAnimation { duration: th.duration; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: th.durationFast } }

        ColumnLayout {
            id: bodyCol
            width: parent.width - th.cardPadding * 2
            x: th.cardPadding
            anchors.top: parent.top
            anchors.topMargin: th.sp4
            spacing: th.sp6
            ColumnLayout { id: body; Layout.fillWidth: true; spacing: th.sp6 }
        }
    }
}
