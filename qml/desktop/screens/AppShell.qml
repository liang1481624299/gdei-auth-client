import QtQuick
import QtQuick.Controls
import "../theme"
import "../components"

// AppShell.qml — 桌面版主框架 / Desktop shell.
// 左侧 216 导航 + 右侧（顶栏 64 / 可滚动内容区 / 状态栏 28）。
// 页面内容投进 pageColumn，按顺序纵向排列；块间用 Item 占位控制间距。
Item {
    id: root

    property string current: "home"
    property string pageTitle: "控制台"
    default property alias content: pageColumn.data

    signal navigate(string screen)

    AppSidebar {
        id: rail
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        current: root.current
        onNavigate: function (screen) { root.navigate(screen) }
    }

    Item {
        id: main
        anchors.left: rail.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        AppTopbar {
            id: topbar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            title: root.pageTitle
            onOpenCommandPalette: commandPalette.open()
            onOpenLogs: root.navigate("logs")
            onOpenDiagnostics: root.navigate("diagnostics")
            onThemeModeRequested: function (mode) {
                if (Theme.hasBackend)
                    app.applyTheme(mode)
                else
                    Theme.previewMode = mode
            }
        }

        AppStatusbar {
            id: statusbar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
        }

        Flickable {
            id: contentFlick
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: topbar.bottom
            anchors.bottom: statusbar.top
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: pageColumn.implicitHeight + Theme.contentPaddingTop + Theme.contentPaddingBottom
            flickableDirection: Flickable.VerticalFlick

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: pageColumn
                x: Math.max(Theme.contentPaddingX,
                            (contentFlick.width
                             - Math.min(contentFlick.width - Theme.contentPaddingX * 2, Theme.contentMaxWidth)) / 2)
                y: Theme.contentPaddingTop
                width: Math.min(contentFlick.width - Theme.contentPaddingX * 2, Theme.contentMaxWidth)
                spacing: 0
            }
        }
    }

    CommandPalette {
        id: commandPalette
        onScreenChosen: function (screen) { root.navigate(screen) }
    }
}
