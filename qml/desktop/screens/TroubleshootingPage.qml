import QtQuick
import "../theme"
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

    // 指南是固定帮助文案，不依赖后端；放在页面自身，避免混入模拟数据单例。
    readonly property var guides: [
        { id: "login",       title: "无法登录校园网",   summary: "先确认网络环境，再检查账号与门户状态。",
          steps: ["确认已连接学校网络。使用校园有线网络、校内 Wi-Fi 或学校 VPN；手机流量与家庭宽带无法访问认证门户。",
                  "确认学校门户本身可用。在浏览器中打开学校统一认证平台，使用同一账号密码尝试登录。",
                  "检查账号是否被限制。如果网页端也无法登录，请联系学校信息中心，不要在客户端反复重试。",
                  "运行网络诊断。检查 DNS、Portal 连通性与网卡选择是否正确。"],
          note: "客户端不会修改学校密码，也不会保存失败请求中的账号或口令。", icon: "lock" },
        { id: "offline",     title: "在线后频繁掉线",   summary: "保活探测会按随机间隔运行，偶发重连属于正常现象。",
          steps: ["确认网线或 Wi-Fi 连接稳定。检查路由器、网卡驱动与校园网供电时段。",
                  "不要同时运行多个认证工具。不同客户端反复认证可能互相覆盖门户会话。",
                  "检查保活间隔。默认在 120–180 秒间随机探测，过短可能被门户限流。",
                  "查看系统日志。搜索“保活”“认证失败”“403”等关键词，确认失败发生的阶段。"],
          note: "", icon: "wifioff" },
        { id: "discovery",   title: "发现不到其他设备", summary: "内网发现只在校内二层局域网运行，不会扫描公网。",
          steps: ["确认双方都安装并运行 GDEI Connect。未安装客户端的设备只会作为非可信节点出现。",
                  "确认连接同一交换网络。部分宿舍楼、教学楼或访客 Wi-Fi 会隔离组播与二层通信。",
                  "确认发现服务已开启。在内网发现页检查开关与网络边界状态。",
                  "等待一个心跳周期。节点默认每 30 秒广播一次，离线 90 秒后清理。"],
          note: "客户端不进行全网段扫描，也不使用 UPnP、端口映射或公网中继。", icon: "radar" },
        { id: "ocr",         title: "验证码无法识别或登录失败", summary: "验证码由本机离线 OCR 识别，图片不会上传。",
          steps: ["核对识别结果。自动识别后请确认字符是否正确，再手动提交。",
                  "缺少 Python 或 OCR 模块时。客户端会自动退回手输，不影响正常认证。",
                  "连续失败时停止尝试。门户可能临时限制登录，请稍后重试或使用学校网页端。",
                  "不要频繁刷新验证码。刷新会使当前验证码失效，并增加门户压力。"],
          note: "", icon: "eye" },
        { id: "logs",        title: "查看与导出日志",   summary: "日志仅保存在本机，可在问题反馈时提供脱敏后的记录。",
          steps: ["打开日志与事件。按级别筛选 INFO、WARN 或 ERROR。",
                  "记录问题发生时间。时间精确到秒，便于对应认证、保活与发现事件。",
                  "导出脱敏日志。密码、Cookie 和 Token 会在导出前自动移除。",
                  "附上网络诊断结果。不要把完整账号密码或验证码写进反馈内容。"],
          note: "", icon: "terminal" }
    ]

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
                model: root.guides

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
                model: root.guides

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
