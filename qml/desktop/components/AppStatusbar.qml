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
            Icon {
                name: "shield"
                iconSize: 12
                tint: typeof app !== "undefined" && app && app.auth.online
                      ? Theme.success : Theme.muted
                anchors.verticalCenter: parent.verticalCenter
            }
            Txt {
                text: typeof app !== "undefined" && app && app.auth.online
                      ? "安全连接" : "未连接"
                size: Theme.textXs
                tone: typeof app !== "undefined" && app && app.auth.online
                      ? "success" : "muted"
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Row {
            spacing: 5
            anchors.verticalCenter: parent.verticalCenter
            Icon { name: "radar"; iconSize: 12; tint: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
            Txt {
                text: typeof app !== "undefined" && app && app.lanDiscovery.running
                      ? "发现服务已启动" : "发现服务未启动"
                size: Theme.textXs
                tone: "muted"
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Row {
            spacing: 5
            anchors.verticalCenter: parent.verticalCenter
            Icon { name: "clock"; iconSize: 12; tint: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
            Txt {
                text: typeof app !== "undefined" && app && app.auth.keepAliveRunning
                      ? "自动保活运行中" : "自动保活未启动"
                size: Theme.textXs
                tone: "muted"
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 22
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16

        Txt { text: "局域网模式"; size: Theme.textXs; tone: "muted" }
        Txt {
            text: typeof app !== "undefined" && app ? "v" + app.appVersion : "—"
            size: Theme.textXs
            tone: "muted"
        }
    }
}
