import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// ListRow —— HIG 分组列表行（设置 / 详情 / 入口统一行样式）。
// Grouped list row: leading icon tile, title + subtitle, optional value, optional
// trailing control and chevron, hairline divider. 52dp minimum height, 44dp hit target.
// 使用方把尾随控件（开关 / 徽章 / 按钮）作为子项放入即可，自动右对齐。
QQC.Button {
    id: root
    Theme { id: th }

    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    // 行首图标方块：HIG 设置页样式（圆角小方块 + 图标），默认中性色避免语义混用。
    property bool iconTile: true
    property color iconColor: th.secondaryLabel
    property string value: ""
    property string valuePlaceholder: ""
    property bool showChevron: false
    // 行底分隔线：列表内除最后一行外建议开启。
    property bool divider: false
    property bool interactive: true

    default property alias trailingContent: trailingHost.data

    readonly property int dividerInset: (iconName.length > 0 && iconTile)
                                        ? th.rowPaddingH + th.iconTile + th.sp6
                                        : th.rowPaddingH

    implicitHeight: Math.max(th.rowHeight, contentRow.implicitHeight + th.sp4 * 2)
    implicitWidth: contentRow.implicitWidth + leftPadding + rightPadding
    leftPadding: th.rowPaddingH
    rightPadding: th.rowPaddingH
    topPadding: th.sp2
    bottomPadding: th.sp2
    hoverEnabled: root.interactive
    focusPolicy: root.interactive ? Qt.StrongFocus : Qt.NoFocus
    opacity: root.enabled ? 1.0 : 1.0

    Accessible.role: Accessible.Button
    Accessible.name: root.subtitle.length > 0 ? root.title + ", " + root.subtitle : root.title
    Accessible.onPressAction: root.clicked()

    contentItem: RowLayout {
        id: contentRow
        spacing: th.sp6

        // 行首图标方块 / leading icon tile
        Rectangle {
            visible: root.iconName.length > 0 && root.iconTile
            Layout.preferredWidth: th.iconTile
            Layout.preferredHeight: th.iconTile
            Layout.alignment: Qt.AlignVCenter
            radius: th.iconTileRadius
            color: th.fill(root.iconColor, th.isDark ? 0.20 : 0.14)

            Icon {
                anchors.centerIn: parent
                name: root.iconName
                iconSize: th.dp(17)
                tint: root.iconColor
            }
        }

        Icon {
            visible: root.iconName.length > 0 && !root.iconTile
            name: root.iconName
            iconSize: th.dp(20)
            tint: root.iconColor
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: th.sp1
            Layout.alignment: Qt.AlignVCenter

            QQC.Label {
                text: root.title
                visible: text.length > 0
                color: th.text
                font.pixelSize: th.fontBody
                font.weight: th.weightRegular
                lineHeight: th.lineHeightList
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }

            QQC.Label {
                text: root.subtitle
                visible: text.length > 0
                color: th.secondaryLabel
                font.pixelSize: th.fontFootnote
                lineHeight: th.lineHeightList
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }
        }

        QQC.Label {
            text: root.value.length > 0 ? root.value : root.valuePlaceholder
            visible: text.length > 0
            color: th.secondaryLabel
            font.pixelSize: th.fontBody
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            Layout.maximumWidth: Math.max(th.dp(80), root.width * 0.45)
            Layout.alignment: Qt.AlignVCenter
        }

        // 尾随控件槽位 / trailing controls slot
        RowLayout {
            id: trailingHost
            spacing: th.sp2
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.preferredWidth: implicitWidth
        }

        Icon {
            name: "chevronRight"
            iconSize: th.dp(15)
            tint: th.quaternaryLabel
            visible: root.showChevron
            Layout.alignment: Qt.AlignVCenter
        }
    }

    background: Item {
        Rectangle {
            anchors.fill: parent
            color: !root.interactive ? "transparent"
                 : root.down ? th.controlPressed
                 : root.hovered ? th.controlHover
                 : "transparent"
            Behavior on color { ColorAnimation { duration: th.durationFast } }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: root.dividerInset
            height: th.dp(1)
            color: th.separator
            visible: root.divider
        }

        // 键盘焦点环（HIG：可聚焦控件必须有可见焦点）
        Rectangle {
            anchors.fill: parent
            anchors.margins: th.dp(2)
            radius: th.radiusSmall
            color: "transparent"
            border.width: th.dp(2)
            border.color: th.focusRing
            visible: root.activeFocus && root.interactive
        }
    }
}
