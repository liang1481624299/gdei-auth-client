import QtQuick
import "../theme"

// SettingsCard.qml — 设置分组卡片 / Settings section card.
// 对应 app.css 的 .settings-section：标题区 + 内容区，行间 1px 分隔。
Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool danger: false
    default property alias body: bodyColumn.data

    implicitHeight: headItem.height + bodyColumn.implicitHeight + 8
    height: implicitHeight
    radius: Theme.radius
    color: Theme.surface
    border.width: 1
    border.color: root.danger ? Theme.dangerBorder : Theme.line

    // ---- 标题区 / Head ----
    Item {
        id: headItem
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: headColumn.implicitHeight + 26

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.line
        }

        Column {
            id: headColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: 13
            spacing: 3

            Txt {
                text: root.title
                size: Theme.textMd
                weight: Font.DemiBold
                color: root.danger ? Theme.danger : Theme.text
            }

            Txt {
                text: root.subtitle
                size: Theme.textXs
                tone: "muted"
                visible: root.subtitle.length > 0
            }
        }
    }

    // ---- 内容区 / Body：padding 4 18 ----
    Column {
        id: bodyColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headItem.bottom
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 4
        spacing: 0
    }
}
