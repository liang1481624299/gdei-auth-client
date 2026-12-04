import QtQuick
import "../theme"
import "../state"
import "../components"

// SettingsPage.qml — 设置 / Settings.
// 对应 design/desktop/settings.html：左侧分组导航 + 右侧分组卡片 + 底部保存条。
AppShell {
    id: root

    current: "settings"
    pageTitle: "设置"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    property string activeSection: "general"

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "设置"
            subtitle: "配置校园网连接、自动保活、发现权限与客户端外观。"

            Btn {
                label: "恢复默认"
                onClicked: {
                    AppState.resetAll()
                    toast.flash("已恢复默认设置 · 演示原型")
                }
            }
        }
    }

    Item { width: 1; height: 22 }

    // ---- 分组卡片（左侧栏目导航已移除，内容占满整宽）----
    Column {
        width: parent.width
        spacing: 18

        // 常规
        SettingsCard {
            width: parent.width
            title: "常规"
            subtitle: "启动与登录行为。"

            SettingRow {
                width: parent.width
                title: "启动时自动登录"
                detail: "使用已保存的校园账号完成认证，并自动启动内网发现。"

                Toggle {
                    width: 40
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: AppState.autoLogin
                    onCheckedChanged: AppState.autoLogin = checked
                }
            }

            SettingRow {
                width: parent.width
                title: "记住校园网密码"
                detail: "密码经系统安全存储加密后保存在本机。"

                Toggle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: AppState.rememberPassword
                    onCheckedChanged: AppState.rememberPassword = checked
                }
            }

            SettingRow {
                width: parent.width
                title: "关闭窗口时最小化到托盘"
                detail: "保持保活与发现服务在后台运行。"
                last: true

                Toggle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: AppState.minimizeToTray
                    onCheckedChanged: AppState.minimizeToTray = checked
                }
            }
        }

        // 网络与认证
        SettingsCard {
            width: parent.width
            title: "网络与认证"
            subtitle: "门户地址、保活策略与超时设置。"

            SettingRow {
                width: parent.width
                title: "门户地址"
                detail: "默认使用学校统一认证门户。"
                AppInput { anchors.fill: parent; text: AppState.host }
            }

            SettingRow {
                width: parent.width
                title: "保活探测间隔"
                detail: "在设定区间内随机抖动，避免固定频率请求。"
                controlWidth: 220

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    AppInput { width: 78; text: String(AppState.keepAliveMin) }
                    Txt { text: "至"; size: Theme.textSm; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
                    AppInput { width: 78; text: String(AppState.keepAliveMax) }
                    Txt { text: "秒"; size: Theme.textSm; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            SettingRow {
                width: parent.width
                title: "离线判定"
                detail: "连续探测失败达到此次数后判定为离线。"
                controlWidth: 100
                AppInput { anchors.fill: parent; text: String(AppState.offlineThreshold) }
            }

            SettingRow {
                width: parent.width
                title: "请求超时"
                detail: "连接与探测请求的最长等待时间。"
                controlWidth: 140
                last: true

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    AppInput { width: 90; text: String(AppState.requestTimeout) }
                    Txt { text: "秒"; size: Theme.textSm; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }

        // 内网发现
        SettingsCard {
            width: parent.width
            title: "内网发现"
            subtitle: "控制节点发现与对外可见范围。"

            SettingRow {
                width: parent.width
                title: "上线后自动开始发现"
                detail: "仅在识别到合规的校内二层网卡时启动。"

                Toggle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: AppState.autoStartDiscovery
                    onCheckedChanged: AppState.autoStartDiscovery = checked
                }
            }

            SettingRow {
                width: parent.width
                title: "发现页昵称"
                detail: "其他节点在内网发现中看到的名字。"
                AppInput { anchors.fill: parent; text: AppState.userName }
            }

            SettingRow {
                width: parent.width
                title: "隔离 VPN 与隧道网段"
                detail: "始终开启，防止内网能力扩展到公网或隧道网络。"
                controlWidth: 90
                last: true

                Badge {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "强制启用"
                }
            }
        }

        // 安全
        SettingsCard {
            width: parent.width
            title: "安全"
            subtitle: "证书、验证码与本地数据保护。"

            SettingRow {
                width: parent.width
                title: "严格校验证书"
                detail: "推荐保持开启。忽略证书错误会降低连接安全性。"

                Toggle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: AppState.strictCertificates
                    onCheckedChanged: AppState.strictCertificates = checked
                }
            }

            SettingRow {
                width: parent.width
                title: "本地验证码 OCR"
                detail: "在本机识别验证码，图片不会上传或访问外网。"

                Toggle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: AppState.localOcr
                    onCheckedChanged: AppState.localOcr = checked
                }
            }

            SettingRow {
                width: parent.width
                title: "受信任的 CA 证书"
                detail: "管理用户手动导入的证书信任锚。"
                controlWidth: 110
                last: true

                Btn {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "管理证书"
                    onClicked: toast.flash("打开证书管理 · 演示原型")
                }
            }
        }

        // 外观与语言
        SettingsCard {
            width: parent.width
            title: "外观与语言"
            subtitle: "设置会立即应用并保存在本机。"

            SettingRow {
                width: parent.width
                title: "界面主题"
                detail: "跟随系统或固定使用浅色、深色。"
                controlWidth: 230

                SegmentedTabs {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    items: ["跟随系统", "浅色", "深色"]
                    currentIndex: Theme.mode
                    onSelected: function (index) {
                        Theme.previewMode = index
                        AppState.themeMode = index === 1 ? "浅色" : (index === 2 ? "深色" : "跟随系统")
                        if (Theme.hasBackend)
                            app.applyTheme(index)
                    }
                }
            }

            SettingRow {
                width: parent.width
                title: "暗色配色"
                detail: "深色模式下使用；五套方案即时生效。"
                controlWidth: 370
                visible: Theme.isDark

                SegmentedTabs {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    items: ["A 暖石墨", "B 冷岩灰", "C 纯黑", "D 深海蓝", "E 靛夜"]
                    currentIndex: Theme.darkScheme
                    onSelected: function (index) {
                        Theme.previewScheme = index
                        if (Theme.hasBackend)
                            app.applyDarkScheme(index)
                    }
                }
            }

            SettingRow {
                width: parent.width
                title: "界面语言"
                detail: "内置简体中文、繁体中文、英文与日文。"
                last: true

                AppSelect {
                    anchors.fill: parent
                    options: ["简体中文", "繁體中文", "English (UK)", "日本語"]
                    selectedIndex: 0
                }
            }
        }

        // 关于
        SettingsCard {
            width: parent.width
            title: "关于"
            subtitle: "GDEI Connect · 校园内网连接与协作客户端"

            SettingRow {
                width: parent.width
                title: "客户端版本"
                controlWidth: 100

                Txt {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "0.3.3"
                    size: Theme.textSm
                    weight: Font.Medium
                }
            }

            SettingRow {
                width: parent.width
                title: "Qt 运行时"
                controlWidth: 100

                Txt {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "6.8.3"
                    size: Theme.textSm
                    weight: Font.Medium
                }
            }

            SettingRow {
                width: parent.width
                title: "许可证"
                detail: "LGPL-3.0 · 第三方声明"
                controlWidth: 130
                last: true

                Btn {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "查看许可证 ↗"
                    onClicked: toast.flash("演示原型 · LGPL-3.0")
                }
            }
        }

        // 底部保存条
        Rectangle {
            width: parent.width
            height: 54
            radius: Theme.radius
            color: Theme.surface
            border.width: 1
            border.color: Theme.line

            Txt {
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                text: "设置自动保存在本机"
                size: Theme.textXs
                tone: "muted"
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Btn { label: "取消" }
                Btn {
                    label: "保存设置"
                    variant: "primary"
                    onClicked: toast.flash("设置已保存 · 演示原型")
                }
            }
        }

        Item { width: 1; height: 8 }
    }

    Toast { id: toast }
}
