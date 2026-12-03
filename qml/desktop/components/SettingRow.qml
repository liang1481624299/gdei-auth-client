import QtQuick
import "../theme"

// SettingRow.qml — 设置行 / Setting row.
// 对应 app.css 的 .setting-row：左文案（标题 12 + 说明 11 灰），右控件区（宽 220）。
Item {
    id: root

    property string title: ""
    property string detail: ""
    property int controlWidth: 220
    property int controlHeight: 34
    property bool last: false
    default property alias control: controlSlot.data

    implicitHeight: Math.max(copyColumn.implicitHeight, root.controlHeight) + 24
    height: implicitHeight
    width: parent ? parent.width : 600

    Rectangle {
        visible: !root.last
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.line
    }

    Column {
        id: copyColumn
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: controlSlot.left
        anchors.rightMargin: 24
        spacing: 3

        Txt {
            text: root.title
            size: Theme.textSm
            weight: Font.Medium
        }

        Txt {
            width: parent.width
            text: root.detail
            size: Theme.textXs
            tone: "muted"
            wrapMode: Text.WordWrap
            visible: root.detail.length > 0
        }
    }

    Item {
        id: controlSlot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: root.controlWidth
        height: root.controlHeight
    }
}
