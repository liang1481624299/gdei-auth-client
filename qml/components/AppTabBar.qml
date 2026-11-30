import QtQuick
import QtQuick.Layouts
import "../theme"
import "."

// AppTabBar —— HIG 底部标签栏：四等分、图标 + 标签、顶部细分隔线。
// Bottom tab bar, four equal tabs with icon + label; the bar sits on the card
// surface with a single hairline separators — no drop shadow, no rounded outer edge.
Rectangle {
    id: root
    Theme { id: th }

    property int currentIndex: 0
    signal tabSelected(int index)

    implicitHeight: th.navBarHeight
    color: th.card

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: th.dp(1)
        color: th.separator
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        AppTabButton {
            text: (app.i18n.dictionary["nav.home"])
            iconName: "home"
            selected: root.currentIndex === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            onClicked: root.tabSelected(0)
        }

        AppTabButton {
            text: (app.i18n.dictionary["nav.devices"])
            iconName: "server"
            selected: root.currentIndex === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            onClicked: root.tabSelected(1)
        }

        AppTabButton {
            text: (app.i18n.dictionary["nav.discover"])
            iconName: "bolt"
            selected: root.currentIndex === 2
            Layout.fillWidth: true
            Layout.fillHeight: true
            onClicked: root.tabSelected(2)
        }

        AppTabButton {
            text: (app.i18n.dictionary["nav.mine"])
            iconName: "person"
            selected: root.currentIndex === 3
            showBadge: app.events.unreadCount > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            onClicked: root.tabSelected(3)
        }
    }
}
