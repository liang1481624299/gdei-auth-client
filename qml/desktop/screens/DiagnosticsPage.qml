import QtQuick
import "../theme"
import "../state"
import "../components"

// DiagnosticsPage.qml — 网络诊断 / Network diagnostics.
// 对应 design/desktop/diagnostics.html：诊断结果列表 + 延迟图 + 右侧摘要。
// 三个状态：default（检查完成）/ running（检查中）/ error（发现问题）。
AppShell {
    id: root

    current: "diagnostics"
    pageTitle: "网络诊断"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    property string pageState: "default"   // default | running | error

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "网络诊断"
            subtitle: "检查本机网卡、校园认证、DNS 与外网连通性。"

            Btn {
                label: "查看异常状态"
                onClicked: root.pageState = root.pageState === "error" ? "default" : "error"
            }
            Btn {
                label: "开始诊断"
                iconName: "activity"
                variant: "primary"
                onClicked: {
                    root.pageState = "running"
                    runTimer.restart()
                }
            }
        }
    }

    Timer {
        id: runTimer
        interval: 900
        onTriggered: {
            root.pageState = "default"
            toast.flash("诊断完成 · 5 项通过")
        }
    }

    Item { width: 1; height: 22 }

    Row {
        width: parent.width
        spacing: 16

        // ---- 左栏 ----
        Column {
            width: parent.width - 316
            spacing: 16

            // 诊断结果
            Rectangle {
                width: parent.width
                height: resultColumn.implicitHeight
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: resultColumn
                    width: parent.width

                    Item {
                        width: parent.width
                        height: 46

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: Theme.line
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            Txt { text: "诊断结果"; size: Theme.textBase; weight: Font.DemiBold }
                            StatusPill {
                                label: root.pageState === "running" ? "检查中"
                                     : root.pageState === "error" ? "1 项异常"
                                     : "5 项通过"
                                variant: root.pageState === "error" ? "warning" : "success"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        Txt {
                            anchors.right: parent.right
                            anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            text: "最近检查：13:42:36"
                            size: Theme.textXs
                            tone: "muted"
                        }
                    }

                    Repeater {
                        model: AppState.diagnostics

                        delegate: Item {
                            width: resultColumn.width
                            height: 58

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: index === AppState.diagnostics.length - 1 ? 0 : 1
                                color: Theme.line
                            }

                            Rectangle {
                                id: diagSymbol
                                x: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30
                                height: 30
                                radius: 15
                                color: modelData.ok ? Theme.successSoft
                                                    : (root.pageState === "error" ? Theme.warningSoft : Theme.warningSoft)

                                Icon {
                                    anchors.centerIn: parent
                                    name: modelData.ok ? "check" : "info"
                                    iconSize: 15
                                    tint: modelData.ok ? Theme.success : Theme.warning
                                }
                            }

                            Column {
                                anchors.left: diagSymbol.right
                                anchors.leftMargin: 12
                                anchors.right: diagTime.left
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Txt {
                                    text: modelData.title
                                    size: Theme.textSm
                                    weight: Font.Medium
                                    color: Theme.text
                                }
                                Txt {
                                    width: parent.width
                                    text: modelData.detail
                                    size: Theme.textXs
                                    tone: "muted"
                                    elide: Text.ElideRight
                                }
                            }

                            Txt {
                                id: diagTime
                                anchors.right: parent.right
                                anchors.rightMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.time
                                size: Theme.textXs
                                tone: modelData.ok ? "muted" : "muted"
                            }
                        }
                    }
                }
            }

            // 延迟图
            Rectangle {
                width: parent.width
                height: 186
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Item {
                    id: chartHead
                    x: 18
                    y: 14
                    width: parent.width - 36
                    height: 22

                    Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "最近 30 分钟延迟"; size: Theme.textBase; weight: Font.DemiBold }
                    Txt { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "平均 12 ms · 最高 18 ms"; size: Theme.textXs; tone: "muted" }
                }

                Item {
                    id: chartArea
                    x: 18
                    y: chartHead.y + chartHead.height + 14
                    width: parent.width - 36
                    height: 110

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Theme.line
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        spacing: 4

                        Repeater {
                            model: [38, 46, 34, 56, 43, 48, 37, 61, 44, 35, 51, 40,
                                    43, 31, 37, 45, 34, 40, 29, 36, 32, 43, 38, 34,
                                    37, 30, 35, 32, 26]

                            delegate: Rectangle {
                                width: (parent.width - (29 - 1) * 4) / 29
                                height: 110 * modelData / 100
                                radius: 2
                                anchors.bottom: parent.bottom
                                color: index === 28 ? Theme.brand : Theme.chartBarIdle
                            }
                        }
                    }
                }

                Row {
                    x: 18
                    y: parent.height - 22
                    width: parent.width - 36
                    spacing: 0

                    Repeater {
                        model: ["13:12", "13:18", "13:24", "13:30", "13:36", "13:42"]

                        delegate: Txt {
                            width: parent.width / 6
                            text: modelData
                            size: Theme.textXs
                            tone: "muted"
                            horizontalAlignment: index === 0 ? Text.AlignLeft
                                                 : index === 5 ? Text.AlignRight
                                                               : Text.AlignHCenter
                        }
                    }
                }
            }
        }

        // ---- 右栏 ----
        Column {
            width: 300
            spacing: 16

            Rectangle {
                width: parent.width
                height: summaryColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: summaryColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 18

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "诊断摘要"; size: Theme.textSm; weight: Font.DemiBold }
                        Badge {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            label: root.pageState === "error" ? "需要关注" : "网络健康"
                            variant: root.pageState === "error" ? "neutral" : "success"
                        }
                    }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow { width: parent.width; label: "通过项目"; value: root.pageState === "error" ? "4 / 6" : "5 / 6" }
                        InfoRow { width: parent.width; label: "检查耗时"; value: "1.8 秒" }
                        InfoRow { width: parent.width; label: "丢包率";   value: "0%" }
                        InfoRow { width: parent.width; label: "平均延迟"; value: "12 ms" }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: helpColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: helpColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Txt { text: "需要帮助？"; size: Theme.textSm; weight: Font.DemiBold; height: 18 }

                    Item { width: 1; height: 10 }

                    Txt {
                        width: parent.width
                        text: "如果校园网认证失败，先确认当前连接的是学校有线网络或校内 Wi-Fi，再检查账号是否能在学校门户正常登录。"
                        size: Theme.textXs
                        tone: "muted"
                        wrapMode: Text.WordWrap
                    }

                    Item { width: 1; height: 14 }

                    Column {
                        width: parent.width
                        spacing: 8

                        Btn {
                            width: parent.width
                            label: "查看排查指南"
                            onClicked: root.navigationRequested("troubleshooting")
                        }
                        Btn {
                            width: parent.width
                            label: "导出诊断日志"
                            onClicked: root.navigationRequested("logs")
                        }
                    }
                }
            }
        }
    }

    Toast { id: toast }
}
