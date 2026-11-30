import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"

// BaseCard —— HIG 分组卡片（内容型）。
// Grouped content card: rounded 12, one hairline border, 16dp padding, 16pt semibold
// header with an optional 12pt secondary subtitle and a trailing action slot.
// 静态卡片默认不响应 hover（HIG：视觉边界必须与可点范围一致）。
Rectangle {
    id: root
    Theme { id: th }

    property string title: ""
    property string subtitle: ""
    property Component actions: null      // 头部右侧操作（可选）
    property bool hoverable: false
    property int cardPadding: th.cardPadding
    property color borderColor: th.isDark ? "#2C2C2E" : th.border
    property color backgroundColor: th.card
    property int cornerRadius: th.radiusCard

    default property alias content: body.data

    implicitWidth: Math.max(body.implicitWidth, headerRow.implicitWidth) + cardPadding * 2
    implicitHeight: headerRow.visible
                    ? headerRow.implicitHeight + (body.children.length > 0 ? th.sp6 : 0)
                      + body.implicitHeight + cardPadding * 2
                    : body.implicitHeight + cardPadding * 2

    color: (hoverable && hoverHandler.hovered) ? th.secondaryBg : root.backgroundColor
    radius: root.cornerRadius
    border.width: 1
    border.color: root.borderColor

    Behavior on color { ColorAnimation { duration: th.duration } }

    HoverHandler { id: hoverHandler; enabled: root.hoverable }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.cardPadding
        spacing: th.sp6

        RowLayout {
            id: headerRow
            Layout.fillWidth: true
            spacing: th.sp4
            visible: root.title.length > 0 || root.subtitle.length > 0 || actionsLoader.item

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
                id: actionsLoader
                sourceComponent: root.actions
                Layout.alignment: Qt.AlignTop
            }
        }

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: th.sp6
        }
    }
}
