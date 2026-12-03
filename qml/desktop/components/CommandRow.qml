import QtQuick
import "../theme"

// CommandRow.qml — 命令面板行 / Command palette row.
Item {
    id: root

    property string title: ""
    property string iconName: ""
    property string shortcut: ""
    property bool selected: false
    property bool hovered: false

    signal clicked()

    height: 38

    Rectangle {
        anchors.fill: parent
        radius: 7
        color: (root.selected || root.hovered) ? Theme.brandSoft : "transparent"
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Icon {
            name: root.iconName
            iconSize: 16
            tint: Theme.muted
            anchors.verticalCenter: parent.verticalCenter
        }

        Txt {
            text: root.title
            size: Theme.textSm
            color: (root.selected || root.hovered) ? Theme.brandHover : Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: shortcutLabel.implicitWidth + 10
        height: 18
        radius: 4
        color: Theme.surface
        border.width: 1
        border.color: Theme.line

        Txt {
            id: shortcutLabel
            anchors.centerIn: parent
            text: root.shortcut
            size: Theme.textXs
            tone: "muted"
        }
    }

    HoverHandler {
        onHoveredChanged: root.hovered = hovered
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: root.clicked()
    }
}
