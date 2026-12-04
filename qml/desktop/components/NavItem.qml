import QtQuick
import "../theme"

// NavItem.qml — 侧边栏导航项 / Sidebar nav entry.
// 对应 app.css 的 .nav a 与 .nav a.active：38 高、7 圆角、选中左侧 3px 品牌竖条。
Item {
    id: root

    property string iconName: ""
    property string label: ""
    property string counter: ""
    property bool active: false
    property bool hovered: false

    signal activated()

    implicitHeight: 38
    width: parent ? parent.width : 192

    Rectangle {
        id: bgRect
        anchors.fill: parent
        radius: Theme.radiusNav
        color: root.active ? Theme.brandSoftStrong
                           : (root.hovered ? Theme.surface2 : "transparent")
        Behavior on color { ColorAnimation { duration: Theme.dur } }

        // 选中态左侧竖条：left:-12，宽 3，高 18
        Rectangle {
            visible: root.active
            width: 3
            height: 18
            radius: 0
            anchors.left: parent.left
            anchors.leftMargin: -12
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.brand
        }
    }

    Row {
        id: row
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Icon {
            name: root.iconName
            iconSize: 17
            tint: root.active ? Theme.brandHover : Theme.navIdle
            anchors.verticalCenter: parent.verticalCenter
        }

        Txt {
            text: root.label
            size: Theme.textSm
            weight: root.active ? Font.DemiBold : Font.Normal
            tone: root.active ? "brand" : "text"
            color: root.active ? Theme.brandHover : Theme.navIdle
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // 计数徽标：margin-left auto 的等价实现
    Rectangle {
        visible: root.counter.length > 0
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(20, counterText.implicitWidth + 10)
        height: 17
        radius: 5
        color: Theme.navCounterBg
        border.width: 1
        border.color: Theme.brandBorder

        Txt {
            id: counterText
            anchors.centerIn: parent
            text: root.counter
            size: Theme.textXs
            tone: "brand"
            color: Theme.brandHover
        }
    }

    HoverHandler {
        onHoveredChanged: root.hovered = hovered
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
