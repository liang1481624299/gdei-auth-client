import QtQuick
import "../theme"

// ActivityRow.qml — 动态条目 / Activity row.
// 对应 app.css 的 .activity-row：30 圆形图标、标题 11、说明 11 灰、右侧时间。
Item {
    id: root

    property string title: ""
    property string detail: ""
    property string time: ""
    property string tone: "gray"    // gray | green | blue
    property string iconName: "shield"

    height: 52
    width: parent ? parent.width : 600

    Rectangle {
        anchors.bottom: parent.bottom
        x: 18
        width: parent.width - 36
        height: 1
        color: Theme.activityLine
    }

    // ---- 圆形图标 ----
    Rectangle {
        id: symbol
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        radius: 15
        color: {
            if (root.tone === "green") return Theme.successSoft
            if (root.tone === "blue") return Theme.brandSoft
            return Theme.surface2
        }

        Icon {
            anchors.centerIn: parent
            name: root.iconName
            iconSize: 14
            tint: {
                if (root.tone === "green") return Theme.success
                if (root.tone === "blue") return Theme.brand
                return Theme.muted
            }
        }
    }

    Column {
        anchors.left: symbol.right
        anchors.leftMargin: 11
        anchors.right: timeLabel.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Txt {
            text: root.title
            size: Theme.textXs
            weight: Font.Medium
        }

        Txt {
            width: parent.width
            text: root.detail
            size: Theme.textXs
            tone: "muted"
            elide: Text.ElideRight
        }
    }

    Txt {
        id: timeLabel
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        text: root.time
        size: Theme.textXs
        tone: "muted"
        font.features: { "tnum": 1 }
    }
}
