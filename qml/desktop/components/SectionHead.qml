import QtQuick
import "../theme"

// SectionHead.qml — 区块标题 / Section heading.
// 对应 app.css 的 .section-head：左标题 + 计数，右文字链。
Item {
    id: root

    property string title: ""
    property string count: ""
    property string linkLabel: ""
    property string linkIcon: "chevronRight"

    signal linkClicked()

    implicitHeight: 22
    height: 22
    width: parent ? parent.width : 600

    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Txt { text: root.title; size: Theme.textBase; weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: root.count; size: Theme.textXs; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
    }

    TextLink {
        visible: root.linkLabel.length > 0
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        label: root.linkLabel
        trailingIcon: true
        iconName: root.linkIcon
        onClicked: root.linkClicked()
    }
}
