import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// SectionHeader —— HIG 分组标题（卡片之外的说明行）。
// Grouped section header placed above a card: 13pt semibold secondary label,
// optional trailing text-link action. 与卡片内的 BaseCard.title 区分：这是分组标题，
// 不是卡片标题，因此不带背景、不加边框。
RowLayout {
    id: root
    Theme { id: th }

    property string text: ""
    property Component trailing: null

    Layout.fillWidth: true
    spacing: th.sp4

    QQC.Label {
        text: root.text
        color: th.secondaryLabel
        font.pixelSize: th.fontSubhead
        font.weight: th.weightSemibold
        lineHeight: th.lineHeightList
        wrapMode: Text.Wrap
        Layout.fillWidth: true
        Layout.minimumWidth: 0
    }

    Loader {
        sourceComponent: root.trailing
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
    }
}
