import QtQuick
import "../theme"

// StatusPill.qml — 药丸状态 / Pill status.
// 对应 app.css 的 .status-pill（绿色 + 圆点）。
Item {
    id: root

    property string label: ""
    property string variant: "success"   // success | neutral | warning | danger

    implicitWidth: pillRow.implicitWidth + 16
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: {
            if (root.variant === "neutral") return Theme.surface2
            if (root.variant === "warning") return Theme.warningSoft
            if (root.variant === "danger") return Theme.dangerSoft
            return Theme.successSoft
        }
    }

    Row {
        id: pillRow
        anchors.centerIn: parent
        spacing: 6

        Rectangle {
            width: 5
            height: 5
            radius: 2.5
            anchors.verticalCenter: parent.verticalCenter
            color: {
                if (root.variant === "neutral") return Theme.muted
                if (root.variant === "warning") return Theme.warning
                if (root.variant === "danger") return Theme.danger
                return Theme.success
            }
        }

        Text {
            text: root.label
            font.family: Theme.fontFamily
            font.pixelSize: Theme.textXs
            font.weight: Font.DemiBold
            color: {
                if (root.variant === "neutral") return Theme.muted
                if (root.variant === "warning") return Theme.warning
                if (root.variant === "danger") return Theme.danger
                return Theme.success
            }
        }
    }
}
