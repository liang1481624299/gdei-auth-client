import QtQuick
import "../theme"
import "../state"
import "../components"

// TroubleshootingPage.qml — 排查指南 / Troubleshooting guide.
// 对应 design/desktop/troubleshooting.html：左侧分类导航 + 右侧步骤卡片。
AppShell {
    id: root

    current: "diagnostics"
    pageTitle: "排查指南"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    property string activeGuide: "login"

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "排查指南"
            subtitle: "按现象定位问题，先做最简单的检查。"

            Btn {
                label: "运行网络诊断"
                iconName: "activity"
                variant: "primary"
                onClicked: root.navigationRequested("diagnostics")
            }
        }
    }

    Item { width: 1; height: 22 }

    Row {
        width: parent.width
        spacing: 20

        // ---- 左侧分类 ----
        Column {
            width: 230
            spacing: 3

            Repeater {
                model: AppState.guides

                delegate: Item {
                    width: parent.width
                    height: 34

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusSm
                        color: root.activeGuide === modelData.id ? Theme.brandSoft
                                                                 : (guideHover.containsMouse ? Theme.surface2
                                                                                             : "transparent")
                    }

                    Row {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 9

                        Icon {
                            name: modelData.icon
                            iconSize: 15
                            tint: root.activeGuide === modelData.id ? Theme.brandHover : Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Txt {
                            text: modelData.title
                            size: Theme.textSm
                            weight: root.activeGuide === modelData.id ? Font.DemiBold : Font.Normal
                            color: root.activeGuide === modelData.id ? Theme.brandHover : Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: guideHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeGuide = modelData.id
                    }
                }
            }
        }

        // ---- 右侧步骤卡片 ----
        Column {
            width: parent.width - 250
            spacing: 14

            Repeater {
                model: AppState.guides

                delegate: Rectangle {
                    id: guideCard
                    width: parent.width
                    height: cardColumn.implicitHeight + 44
                    radius: Theme.radius
                    color: Theme.surface
                    border.width: 1
                    border.color: guideCard.highlighted ? Theme.cardHoverBorder : Theme.line

                    readonly property bool highlighted: root.activeGuide === modelData.id

                    Column {
                        id: cardColumn
                        x: 22
                        y: 20
                        width: parent.width - 44
                        spacing: 0

                        Txt { text: modelData.title; size: Theme.textMd; weight: Font.DemiBold }

                        Item { width: 1; height: 6 }

                        Txt {
                            width: parent.width
                            text: modelData.summary
                            size: Theme.textSm
                            tone: "muted"
                            wrapMode: Text.WordWrap
                            lineHeight: 1.75
                        }

                        Item { width: 1; height: 16 }

                        Column {
                            width: parent.width
                            spacing: 12

                            Repeater {
                                model: modelData.steps

                                delegate: Item {
                                    width: parent.width
                                    height: Math.max(22, stepText.implicitHeight)

                                    Rectangle {
                                        id: stepBadge
                                        width: 22
                                        height: 22
                                        radius: 11
                                        color: Theme.brandSoft

                                        Txt {
                                            anchors.centerIn: parent
                                            text: String(index + 1)
                                            size: Theme.textXs
                                            weight: Font.DemiBold
                                            color: Theme.brandHover
                                        }
                                    }

                                    Txt {
                                        id: stepText
                                        anchors.left: stepBadge.right
                                        anchors.leftMargin: 12
                                        anchors.right: parent.right
                                        width: parent.width - 34
                                        text: modelData
                                        size: Theme.textSm
                                        wrapMode: Text.WordWrap
                                        lineHeight: 1.7
                                    }
                                }
                            }
                        }

                        Item {
                            width: 1
                            height: modelData.note.length > 0 ? 14 : 0
                        }

                        Rectangle {
                            visible: modelData.note.length > 0
                            width: parent.width
                            height: noteText.implicitHeight + 24
                            radius: Theme.radiusSm
                            color: Theme.brandSoft

                            Rectangle {
                                width: 3
                                height: parent.height
                                radius: 2
                                color: Theme.brand
                            }

                            Txt {
                                id: noteText
                                x: 14
                                y: 12
                                width: parent.width - 28
                                text: modelData.note
                                size: Theme.textXs
                                tone: "muted"
                                wrapMode: Text.WordWrap
                                lineHeight: 1.7
                            }
                        }
                    }
                }
            }
        }
    }

    Toast { id: toast }
}
