import QtQuick
import "../theme"

// Badge.qml — 状态小标签 / Inline status badge.
// 对应 app.css 的 .badge / .badge.neutral / .badge.blue。
Item {
    id: root

    property string label: ""
    property string variant: "success"   // success | neutral | blue

    implicitWidth: badgeRow.implicitWidth + 12
    implicitHeight: 18

    Rectangle {
        anchors.fill: parent
        radius: 4
        color: {
            if (root.variant === "neutral") return Theme.surface2
            if (root.variant === "blue") return Theme.brandSoft
            return Theme.successSoft
        }
    }

    Row {
        id: badgeRow
        anchors.centerIn: parent
        spacing: 4

        Rectangle {
            width: 4
            height: 4
            radius: 2
            anchors.verticalCenter: parent.verticalCenter
            color: {
                if (root.variant === "neutral") return Theme.muted
                if (root.variant === "blue") return Theme.brandHover
                return Theme.success
            }
        }

        Text {
            text: root.label
            font.family: Theme.fontFamily
            font.pixelSize: Theme.textXs
            color: {
                if (root.variant === "neutral") return Theme.muted
                if (root.variant === "blue") return Theme.brandHover
                return Theme.success
            }
        }
    }
}
