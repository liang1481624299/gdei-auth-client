import QtQuick
import "../theme"

// AppStatusbar.qml — 底部状态栏 / Status bar.
// 对应 components/app-statusbar.html：28 高、白底、上边框。
Item {
    id: root

    implicitHeight: Theme.statusbarHeight
    height: Theme.statusbarHeight

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
    }
    Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: Theme.line
    }

    Row {
        id: leftRow
        anchors.left: parent.left
        anchors.leftMargin: 22
        anchors.verticalCenter: parent.verticalCenter
        spacing: 18

        Row {
            spacing: 5
            anchors.verticalCenter: parent.verticalCenter
            Icon { name: "shield"; iconSize: 12; tint: Theme.success; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: "安全连接"; size: Theme.textXs; tone: "success"; anchors.verticalCenter: parent.verticalCenter }
        }

        Row {
            spacing: 5
            anchors.verticalCenter: parent.verticalCenter
            Icon { name: "radar"; iconSize: 12; tint: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: "发现服务已启动"; size: Theme.textXs; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
        }

        Row {
            spacing: 5
            anchors.verticalCenter: parent.verticalCenter
            Icon { name: "clock"; iconSize: 12; tint: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: "下次保活 13:48"; size: Theme.textXs; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 22
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16

        Txt { text: "局域网模式"; size: Theme.textXs; tone: "muted" }
        Txt { text: "v0.3.3"; size: Theme.textXs; tone: "muted" }
    }
}
