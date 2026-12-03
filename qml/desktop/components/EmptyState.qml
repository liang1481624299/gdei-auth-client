import QtQuick
import "../theme"

// EmptyState.qml — 空列表 / Empty state.
// 对应 app.css 的 .empty-state：图标 + 标题 + 说明 + 主按钮。
Item {
    id: root

    property string iconName: "laptop"
    property string title: ""
    property string detail: ""
    property string actionLabel: ""

    signal actionClicked()

    implicitHeight: 220
    height: 220

    Column {
        anchors.centerIn: parent
        spacing: 8

        Icon {
            name: root.iconName
            iconSize: 32
            tint: Theme.faint
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.title
            size: Theme.textMd
            weight: Font.DemiBold
        }

        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, 300)
            text: root.detail
            size: Theme.textSm
            tone: "muted"
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }

        Btn {
            visible: root.actionLabel.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 4
            label: root.actionLabel
            variant: "primary"
            onClicked: root.actionClicked()
        }
    }
}
