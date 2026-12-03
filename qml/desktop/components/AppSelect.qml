pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import "../theme"

// AppSelect.qml — 下拉选择 / Select.
// 对应 app.css 的 .select：与输入框同高，右侧 chevron。
ComboBox {
    id: root

    property var options: []
    property int selectedIndex: 0

    implicitHeight: 34
    implicitWidth: 220
    leftPadding: 10
    rightPadding: 30

    font.family: Theme.fontFamily
    font.pixelSize: Theme.textSm
    model: root.options
    currentIndex: root.selectedIndex
    hoverEnabled: true

    contentItem: Txt {
        leftPadding: 0
        text: root.displayText
        size: Theme.textSm
        color: Theme.text
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Icon {
        x: root.width - width - 8
        y: (root.height - height) / 2
        name: "chevronDown"
        iconSize: 14
        tint: Theme.muted
    }

    background: Rectangle {
        radius: Theme.radiusSm
        color: root.hovered ? Theme.surface2 : Theme.surface
        border.width: 1
        border.color: Theme.lineStrong
    }

    delegate: ItemDelegate {
        id: dlg

        required property int index
        required property var modelData

        width: root.width
        height: 32
        hoverEnabled: true

        contentItem: Txt {
            leftPadding: 10
            text: dlg.modelData
            size: Theme.textSm
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            color: dlg.highlighted ? Theme.brandSoft : Theme.surface
        }

        highlighted: root.highlightedIndex === dlg.index
    }

    popup: Popup {
        y: root.height + 2
        width: root.width
        implicitHeight: contentItem.implicitHeight
        padding: 4

        background: Rectangle {
            radius: Theme.radiusSm
            color: Theme.surface
            border.width: 1
            border.color: Theme.line
        }

        contentItem: ListView {
            clip: true
            implicitHeight: root.count > 0 ? Math.min(root.count * 32 + 8, 240) : 0
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator { }
        }
    }
}
