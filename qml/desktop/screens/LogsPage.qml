import QtQuick
import "../theme"
import "../state"
import "../components"

// LogsPage.qml — 日志与事件 / Logs and events.
// 对应 design/desktop/logs.html；列表直接渲染 Logger 的内存缓冲。
AppShell {
    id: root

    current: "logs"
    pageTitle: "日志与事件"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
    property string pageFilter: "all"   // all | warn | error
    property int levelFilter: -1        // -1 all, else 0..3
    property double clockTick: 0

    readonly property var allEntries: root.hasBackend ? app.logs.entries : []
    readonly property int warningCount: {
        var count = 0
        for (var i = 0; i < root.allEntries.length; ++i) {
            if (root.allEntries[i].level === 2) ++count
        }
        return count
    }
    readonly property int errorCount: {
        var count = 0
        for (var i = 0; i < root.allEntries.length; ++i) {
            if (root.allEntries[i].level === 3) ++count
        }
        return count
    }

    readonly property var rows: {
        var src = root.allEntries
        var out = []
        for (var i = src.length - 1; i >= 0; --i) {
            var entry = src[i]
            if (root.pageFilter === "warn" && entry.level !== 2) continue
            if (root.pageFilter === "error" && entry.level !== 3) continue
            if (root.levelFilter >= 0 && entry.level !== root.levelFilter) continue
            out.push(entry)
        }
        return out
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.allEntries.length > 0
        onTriggered: root.clockTick = Date.now()
    }

    function levelText(level) {
        if (level === 0) return "DEBUG"
        if (level === 2) return "WARN"
        if (level === 3) return "ERROR"
        return "INFO"
    }

    function levelColor(level) {
        if (level === 2) return Theme.warning
        if (level === 3) return Theme.danger
        return Theme.brandHover
    }

    function levelSoft(level) {
        if (level === 2) return Theme.warningSoft
        if (level === 3) return Theme.dangerSoft
        return Theme.brandSoft
    }

    function startTime() {
        if (root.allEntries.length === 0) return "—"
        return String(root.allEntries[0].time || "—")
    }

    function uptimeText() {
        var tick = root.clockTick
        if (root.allEntries.length === 0) return "—"
        var started = Number(root.allEntries[0].timestamp || 0)
        if (!(started > 0)) return "—"
        var seconds = Math.max(0, Math.floor((Date.now() - started) / 1000))
        var hours = Math.floor(seconds / 3600)
        var minutes = Math.floor((seconds % 3600) / 60)
        var secs = seconds % 60
        if (hours > 0)
            return hours + " 小时 " + minutes + " 分"
        if (minutes > 0)
            return minutes + " 分 " + secs + " 秒"
        return secs + " 秒"
    }

    function exportLog() {
        if (!root.hasBackend) return
        var path = app.logs.exportLog("")
        toast.flash(path.length > 0 ? "已导出到 " + path : "导出失败")
    }

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "日志与事件"
            subtitle: "查看校园认证、保活、发现与系统运行记录。"

            Btn {
                label: "导出日志"
                iconName: "download"
                onClicked: root.exportLog()
            }
            Btn {
                label: "清空显示"
                variant: "primary"
                onClicked: {
                    if (!root.hasBackend) return
                    app.logs.clear()
                    toast.flash("已清空内存日志")
                }
            }
        }
    }

    Item { width: 1; height: 22 }

    Row {
        width: parent.width
        spacing: 16

        // ---- 左栏 ----
        Column {
            width: parent.width - 296
            spacing: 12

            Item {
                width: parent.width
                height: 34

                SegmentedTabs {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    items: ["全部", "警告", "错误"]
                    currentIndex: root.pageFilter === "warn" ? 1
                                  : (root.pageFilter === "error" ? 2 : 0)
                    onSelected: function (index) {
                        root.pageFilter = index === 0 ? "all"
                                         : (index === 1 ? "warn" : "error")
                    }
                }

                AppSelect {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 150
                    options: ["所有级别", "DEBUG", "INFO", "WARN", "ERROR"]
                    selectedIndex: root.levelFilter + 1
                    onActivated: function (index) {
                        root.levelFilter = index - 1
                    }
                }
            }

            // 日志列表
            Rectangle {
                width: parent.width
                height: logColumn.implicitHeight
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: logColumn
                    width: parent.width

                    Repeater {
                        model: root.rows.length > 0
                               ? root.rows
                               : [{ time: "", level: 1, message: "暂无日志" }]

                        delegate: Item {
                            width: logColumn.width
                            height: 62

                            Rectangle {
                                anchors.bottom: parent.bottom
                                x: 16
                                width: parent.width - 32
                                height: index === root.rows.length - 1 ? 0 : 1
                                color: Theme.line
                            }

                            Txt {
                                id: logTime
                                x: 16
                                y: 14
                                text: modelData.time
                                size: Theme.textXs
                                tone: "muted"
                                width: 70
                            }

                            Rectangle {
                                id: levelChip
                                x: 86
                                y: 12
                                width: 48
                                height: 18
                                radius: 4
                                color: root.levelSoft(modelData.level)

                                Txt {
                                    anchors.centerIn: parent
                                    text: root.levelText(modelData.level)
                                    size: Theme.textXs
                                    color: root.levelColor(modelData.level)
                                }
                            }

                            Column {
                                x: 144
                                y: 12
                                width: parent.width - 160
                                spacing: 2

                                Txt {
                                    width: parent.width
                                    text: modelData.message
                                    size: Theme.textSm
                                    weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- 右栏 ----
        Column {
            width: 280
            spacing: 16

            Rectangle {
                width: parent.width
                height: statsColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: statsColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Txt { text: "本次运行"; size: Theme.textSm; weight: Font.DemiBold; height: 18 }
                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow { width: parent.width; label: "首条日志"; value: root.startTime() }
                        InfoRow { width: parent.width; label: "运行时长"; value: root.uptimeText() }
                        InfoRow { width: parent.width; label: "日志条数"; value: String(root.allEntries.length) }
                        InfoRow { width: parent.width; label: "警告";     value: String(root.warningCount) }
                        InfoRow { width: parent.width; label: "错误";     value: String(root.errorCount) }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: noteColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: noteColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Txt { text: "日志说明"; size: Theme.textSm; weight: Font.DemiBold; height: 18 }
                    Item { width: 1; height: 10 }

                    Txt {
                        width: parent.width
                        text: "日志仅保存在本机。导出前会自动移除密码、Cookie 与其他敏感信息，可以放心用于问题反馈。"
                        size: Theme.textXs
                        tone: "muted"
                        wrapMode: Text.WordWrap
                    }

                    Item { width: 1; height: 14 }

                    Btn {
                        width: parent.width
                        label: "排查常见问题"
                        onClicked: root.navigationRequested("troubleshooting")
                    }
                }
            }
        }
    }

    Toast { id: toast }
}
