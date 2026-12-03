import QtQuick
import "../theme"
import "../state"
import "../components"

// LogsPage.qml — 日志与事件 / Logs and events.
// 对应 design/desktop/logs.html：分段筛选 + 日志列表 + 右侧运行统计。
// 三个状态：default（全部）/ events（事件）/ errors（错误与警告）。
AppShell {
    id: root

    current: "logs"
    pageTitle: "日志与事件"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    property string pageState: "default"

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
                onClicked: toast.flash("已导出脱敏日志 · 演示原型")
            }
            Btn {
                label: "清空显示"
                variant: "primary"
                onClicked: toast.flash("日志显示已清空 · 演示原型")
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
                    items: ["全部", "事件", "错误与警告"]
                    currentIndex: root.pageState === "events" ? 1 : (root.pageState === "errors" ? 2 : 0)
                    onSelected: function (index) {
                        root.pageState = index === 0 ? "default" : (index === 1 ? "events" : "errors")
                    }
                }

                AppSelect {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 150
                    options: ["所有级别", "DEBUG", "INFO", "WARN", "ERROR"]
                    selectedIndex: 0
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
                        model: AppState.logs

                        delegate: Item {
                            width: logColumn.width
                            height: 62
                            visible: {
                                if (root.pageState === "errors")
                                    return modelData.level === "WARN" || modelData.level === "ERROR"
                                return true
                            }

                            Rectangle {
                                anchors.bottom: parent.bottom
                                x: 16
                                width: parent.width - 32
                                height: index === AppState.logs.length - 1 ? 0 : 1
                                color: Theme.line
                            }

                            Txt {
                                id: logTime
                                x: 16
                                y: 14
                                text: modelData.time
                                size: Theme.textXs
                                tone: "muted"
                                width: 64
                            }

                            Rectangle {
                                id: levelChip
                                x: 80
                                y: 12
                                width: 42
                                height: 18
                                radius: 4
                                color: {
                                    if (modelData.level === "WARN") return Theme.warningSoft
                                    if (modelData.level === "ERROR") return Theme.dangerSoft
                                    return Theme.brandSoft
                                }

                                Txt {
                                    anchors.centerIn: parent
                                    text: modelData.level
                                    size: Theme.textXs
                                    color: {
                                        if (modelData.level === "WARN") return Theme.warning
                                        if (modelData.level === "ERROR") return Theme.danger
                                        return Theme.brandHover
                                    }
                                }
                            }

                            Column {
                                x: 132
                                y: 12
                                width: parent.width - 148
                                spacing: 2

                                Txt { text: modelData.title; size: Theme.textSm; weight: Font.Medium }
                                Txt {
                                    width: parent.width
                                    text: modelData.detail
                                    size: Theme.textXs
                                    tone: "muted"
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

                        InfoRow { width: parent.width; label: "启动时间"; value: "12:45:02" }
                        InfoRow { width: parent.width; label: "运行时长"; value: "57 分钟" }
                        InfoRow { width: parent.width; label: "日志条数"; value: "128" }
                        InfoRow { width: parent.width; label: "警告";     value: "1" }
                        InfoRow { width: parent.width; label: "错误";     value: "0" }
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
