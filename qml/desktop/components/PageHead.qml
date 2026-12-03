import QtQuick
import "../theme"

// PageHead.qml — 页面标题区 / Page header.
// 对应 app.css 的 .page-head：标题 24/650，说明 12 灰，右侧按钮组。
// 子元素直接写在这里，会进到右侧按钮组。
Item {
    id: root

    property string title: ""
    property string subtitle: ""
    default property alias actions: actionSlot.data

    implicitHeight: Math.max(titleColumn.implicitHeight, actionSlot.implicitHeight)
    height: implicitHeight
    width: parent ? parent.width : 600

    Column {
        id: titleColumn
        anchors.left: parent.left
        anchors.top: parent.top
        spacing: 5

        Txt {
            text: root.title
            size: Theme.textXl
            weight: Font.DemiBold
        }

        Txt {
            text: root.subtitle
            size: Theme.textSm
            tone: "muted"
            visible: root.subtitle.length > 0
        }
    }

    Row {
        id: actionSlot
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 8
    }
}
