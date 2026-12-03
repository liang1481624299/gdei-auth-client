import QtQuick
import "../theme"

// Card.qml — 分组卡片 / Grouped card.
// 对应 app.css 的 .card：白底、1px 描边、10px 圆角。
Rectangle {
    id: root

    property bool interactive: false
    property bool hovered: false

    radius: Theme.radius
    color: Theme.surface
    border.width: 1
    border.color: interactive && hovered ? Theme.cardHoverBorder : Theme.line

    Behavior on border.color { ColorAnimation { duration: Theme.dur } }

    HoverHandler {
        enabled: root.interactive
        onHoveredChanged: root.hovered = hovered
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    }
}
