import QtQuick
import "../theme"

// InfoRow.qml — 键值行 / Key-value row.
// 对应 app.css 的 .nic-row：左灰标签、右深色值，两端对齐。
Item {
    id: root

    property string label: ""
    property string value: ""
    property color valueColor: Theme.text
    property bool strong: true

    implicitHeight: 17
    height: 17
    width: parent ? parent.width : 240

    Txt {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        size: Theme.textXs
        tone: "muted"
    }

    Txt {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        size: Theme.textXs
        color: root.valueColor
        weight: root.strong ? Font.Medium : Font.Normal
        horizontalAlignment: Text.AlignRight
    }
}
