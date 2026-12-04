import QtQuick
import "../theme"

// DeviceCard.qml — 在线设备卡片 / Online device card.
// 对应 app.css 的 .device-card：34 图标方块、名称 12、说明 11 灰、底部 IP + 时长。
Item {
    id: root

    property string title: ""
    property string subtitle: ""
    property string ip: ""
    property string duration: ""
    property string badgeText: ""
    property bool trusted: false
    property string iconName: "laptop"
    property bool hovered: false

    signal clicked()

    // IP 与在线时长各占一行，长时长不会再和 IP 挤在同一行重叠。
    implicitHeight: 156
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.surface
        border.width: 1
        border.color: root.hovered ? Theme.cardHoverBorder : Theme.line
        y: root.hovered ? -1 : 0

        Behavior on border.color { ColorAnimation { duration: Theme.dur } }
        Behavior on y { NumberAnimation { duration: Theme.dur } }
    }

    // ---- 图标 + 徽标 ----
    Rectangle {
        id: iconTile
        x: 16
        y: 16
        width: 34
        height: 34
        radius: 9
        color: root.trusted ? Theme.brandSoft : Theme.surface2

        Icon {
            anchors.centerIn: parent
            name: root.iconName
            iconSize: 17
            tint: root.trusted ? Theme.brand : Theme.deviceIconText
        }
    }

    Badge {
        visible: root.badgeText.length > 0
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 16
        label: root.badgeText
        variant: root.trusted ? "success" : "neutral"
    }

    Txt {
        id: nameLabel
        x: 16
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: iconTile.y + iconTile.height + 14
        text: root.title
        size: Theme.textSm
        weight: Font.DemiBold
        elide: Text.ElideRight
        width: parent.width - 32
    }

    Txt {
        x: 16
        y: nameLabel.y + nameLabel.height + 2
        width: parent.width - 32
        text: root.subtitle
        size: Theme.textXs
        tone: "muted"
        elide: Text.ElideRight
    }

    // ---- 底部：分隔线 + IP + 时长 ----
    Rectangle {
        id: metaLine
        x: 16
        width: parent.width - 32
        height: 1
        y: parent.height - 54
        color: Theme.rowLine
    }

    Txt {
        x: 16
        y: metaLine.y + 9
        width: parent.width - 32
        text: root.ip
        size: Theme.textXs
        tone: "muted"
        font.features: { "tnum": 1 }
        elide: Text.ElideRight
    }

    Row {
        x: 16
        y: metaLine.y + 27
        spacing: 3

        Icon { name: "clock"; iconSize: 11; tint: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
        Txt {
            width: root.width - 32 - 14
            text: root.duration
            size: Theme.textXs
            tone: "muted"
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    HoverHandler {
        onHoveredChanged: root.hovered = hovered
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler { onTapped: root.clicked() }
}
