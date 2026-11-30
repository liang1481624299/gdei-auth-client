import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// ListGroup —— HIG 分组列表卡片（inset grouped cell）。
// Rounded card that hosts ListRow items edge-to-edge; rows carry their own 16dp
// horizontal padding and hairline dividers so the group reads as one list.
// 也兼容旧用法：给 title / subtitle 时在卡片顶部渲染分组头，下方补一条分隔线。
Rectangle {
    id: root
    Theme { id: th }

    property string title: ""
    property string subtitle: ""
    property Component actions: null
    property int cornerRadius: th.radiusCard
    property color backgroundColor: th.card
    property color borderColor: th.isDark ? "#2C2C2E" : th.border
    property bool headerDivider: true
    property int padding: 0

    default property alias content: body.data

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight
    color: root.backgroundColor
    radius: root.cornerRadius
    border.width: 1
    border.color: root.borderColor
    clip: true

    ColumnLayout {
        id: layout
        width: parent.width
        spacing: 0

        ColumnLayout {
            id: header
            visible: root.title.length > 0 || root.subtitle.length > 0 || headerActions.item !== null
            Layout.fillWidth: true
            Layout.margins: root.padding > 0 ? root.padding : th.cardPadding
            Layout.bottomMargin: root.headerDivider && body.children.length > 0 ? th.sp3 : th.cardPadding
            spacing: th.sp1

            RowLayout {
                Layout.fillWidth: true
                spacing: th.sp4

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: th.sp1

                    QQC.Label {
                        text: root.title
                        visible: text.length > 0
                        color: th.textPrimary
                        font.pixelSize: th.fontHeadline
                        font.weight: th.weightSemibold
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
                        lineHeight: th.lineHeightBody
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                    }
                }

                Loader {
                    id: headerActions
                    sourceComponent: root.actions
                    Layout.alignment: Qt.AlignRight | Qt.AlignTop
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: th.separatorInset
            height: th.dp(1)
            color: th.separator
            visible: header.visible && root.headerDivider && body.children.length > 0
        }

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: 0
        }
    }
}
