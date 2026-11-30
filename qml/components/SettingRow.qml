import QtQuick
import QtQuick.Controls as QQC
import "../theme"
import "."

// SettingRow —— 设置行：图标 + 标题 / 说明 + 尾随控件（开关 / 下拉 / 徽章）。
// Settings row built on the shared HIG list row; trailing controls are added as
// children exactly like before. 图标统一放进圆角方块（HIG 设置页样式）。
ListRow {
    id: root

    // 兼容旧 API：iconContainer 不再切换样式，图标恒为圆角方块。
    property bool iconContainer: true
    // 行首图标：ListRow 底层属性为 iconName，沿用 leadingIcon 调用写法并做绑定转发。
    property string leadingIcon: ""
    // 说明文案：ListRow 底层属性为 subtitle，沿用 description 调用写法并做绑定转发。
    property string description: ""

    iconTile: true
    iconName: root.leadingIcon
    subtitle: root.description
    interactive: false
    hoverEnabled: false
}
