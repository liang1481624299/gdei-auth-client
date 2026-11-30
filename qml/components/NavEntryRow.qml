import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// NavEntryRow —— 页面跳转行：图标 + 标题/副标题 + 可选未读红点 + 右箭头。
// Navigation entry row built on the shared HIG list row.
ListRow {
    id: root

    property bool badge: false

    showChevron: true

    UnreadBadge {
        visible: root.badge && app.events.unreadCount > 0
        Layout.alignment: Qt.AlignVCenter
    }
}
