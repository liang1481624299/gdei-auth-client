import QtQuick
import "../theme"

// SegmentedTabs.qml — 分段标签 / Segmented tabs.
// 对应 app.css 的 .tabs：浅底容器、选中项白底加阴影。
Item {
    id: root

    property var items: []
    property int currentIndex: 0

    signal selected(int index)

    implicitHeight: 34
    implicitWidth: tabRow.implicitWidth + 6
    height: 34

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.surface2
        border.width: 1
        border.color: Theme.line
    }

    Row {
        id: tabRow
        anchors.centerIn: parent
        spacing: 4

        Repeater {
            model: root.items

            delegate: Item {
                width: itemLabel.implicitWidth + 22
                height: 28

                Rectangle {
                    anchors.fill: parent
                    radius: 5
                    color: index === root.currentIndex ? Theme.segmentSelected : "transparent"
                    border.width: index === root.currentIndex ? 1 : 0
                    border.color: Theme.line
                }

                Txt {
                    id: itemLabel
                    anchors.centerIn: parent
                    text: modelData
                    size: Theme.textSm
                    weight: index === root.currentIndex ? Font.DemiBold : Font.Normal
                    color: index === root.currentIndex ? Theme.text : Theme.muted
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(index)
                }
            }
        }
    }
}
