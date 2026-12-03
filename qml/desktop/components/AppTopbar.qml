import QtQuick
import "../theme"

// AppTopbar.qml — 顶部栏 / Top bar.
// 对应 components/app-topbar.html：64 高，面包屑在左，搜索与图标在右，右侧空出 158 给窗口按钮。
Item {
    id: root

    property string section: "工作空间"
    property string title: "控制台"

    signal openCommandPalette()
    signal openLogs()
    signal openDiagnostics()

    implicitHeight: Theme.topbarHeight
    height: Theme.topbarHeight

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
    }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.line
    }

    Row {
        id: crumb
        anchors.left: parent.left
        anchors.leftMargin: 28
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 15
        spacing: 8

        Txt { text: root.section; size: Theme.textSm; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }

        Icon {
            name: "chevronRight"
            iconSize: 12
            tint: Theme.faint
            anchors.verticalCenter: parent.verticalCenter
        }

        Txt {
            text: root.title
            size: Theme.textSm
            weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // ---- 搜索触发器 / Search trigger：210×30，margin-bottom 14 ----
    Rectangle {
        id: searchBox
        width: 210
        height: 30
        radius: Theme.radiusCtl
        anchors.right: bellBtn.left
        anchors.rightMargin: 16
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        color: searchArea.containsMouse ? Theme.surface2 : Theme.surface
        border.width: 1
        border.color: searchArea.containsMouse ? Theme.lineStrong : Theme.line

        MouseArea {
            id: searchArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openCommandPalette()
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.right: parent.right
            anchors.rightMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Icon {
                name: "search"
                iconSize: 14
                tint: Theme.muted
                anchors.verticalCenter: parent.verticalCenter
            }
            Txt {
                text: "搜索页面或操作…"
                size: Theme.textXs
                tone: "muted"
                anchors.verticalCenter: parent.verticalCenter
            }
            Item { width: 1; height: 1 }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            width: keyLabel.implicitWidth + 10
            height: 17
            radius: 4
            color: Theme.surface2

            Txt {
                id: keyLabel
                anchors.centerIn: parent
                text: "Ctrl K"
                size: Theme.textXs
                tone: "muted"
            }
        }
    }

    IconBtn {
        id: bellBtn
        anchors.right: helpBtn.left
        anchors.rightMargin: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 15
        iconName: "bell"
        iconSize: 18
        showDot: true
        onClicked: root.openLogs()
    }

    IconBtn {
        id: helpBtn
        anchors.right: parent.right
        anchors.rightMargin: 158
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 15
        iconName: "help"
        iconSize: 18
        onClicked: root.openDiagnostics()
    }
}
