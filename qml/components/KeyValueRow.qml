import QtQuick
import QtQuick.Controls as QQC
import "../theme"
import "."

// KeyValueRow —— 键值行：左标签（主文字色）+ 右取值（次要色）+ 可选右箭头。
// Key/value row built on the shared HIG list row; dividers are opt-in so long
// detail lists can hide the one after the last row.
ListRow {
    id: root

    property string label: ""
    property bool clickable: false
    property bool chevron: true

    title: root.label
    iconName: ""
    iconTile: false
    interactive: root.clickable
    showChevron: root.chevron && root.clickable
    divider: false
    // 空值统一显示占位符，不出现空白右侧。
    valuePlaceholder: "—"
}
