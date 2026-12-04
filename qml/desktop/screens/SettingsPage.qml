import QtQuick
import QtQuick.Controls
import "../theme"
import "../components"

// SettingsPage.qml — 设置 / Settings.
// 对应 design/desktop/settings.html：分组卡片 + 底部保存条。
// 所有字段来自 ConfigStore；编辑先落在草稿属性，保存时统一校验并落盘。
AppShell {
    id: root

    current: "settings"
    pageTitle: "设置"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    readonly property bool hasBackend: typeof app !== "undefined" && app !== null

    // ---- 草稿字段 / Draft values ----
    property bool draftAutoLogin: false
    property bool draftRememberPassword: false
    property string draftHost: ""
    property string draftKeepaliveMin: "120"
    property string draftKeepaliveMax: "180"
    property string draftOfflineFailThreshold: "3"
    property string draftConnectTimeoutSec: "8"
    property bool draftDiscoverAutoStart: true
    property string draftDiscoverNickname: ""
    property bool draftStrictCertificates: true
    property bool draftOcrEnabled: true
    property int draftThemeMode: 0
    property int draftLang: 0
    property string certMessage: ""

    function syncFromConfig() {
        if (!root.hasBackend)
            return
        root.draftAutoLogin = app.config.autoLogin
        root.draftRememberPassword = app.config.rememberPassword
        root.draftHost = app.config.host
        root.draftKeepaliveMin = String(app.config.keepaliveMinSec)
        root.draftKeepaliveMax = String(app.config.keepaliveMaxSec)
        root.draftOfflineFailThreshold = String(app.config.offlineFailThreshold)
        root.draftConnectTimeoutSec = String(Math.round(app.config.connectTimeoutMs / 1000))
        root.draftDiscoverAutoStart = app.config.discoverAutoStart
        root.draftDiscoverNickname = app.config.discoverNickname
        root.draftStrictCertificates = !app.config.allowInsecureSsl
        root.draftOcrEnabled = app.config.ocrEnabled
        root.draftThemeMode = app.config.themeMode
        root.draftLang = app.i18n.lang
        hostInput.text = root.draftHost
        minInput.text = root.draftKeepaliveMin
        maxInput.text = root.draftKeepaliveMax
        failInput.text = root.draftOfflineFailThreshold
        timeoutInput.text = root.draftConnectTimeoutSec
        nicknameInput.text = root.draftDiscoverNickname
    }

    function saveAll() {
        if (!root.hasBackend) {
            toast.flash("设置服务未就绪")
            return
        }
        var min = parseInt(root.draftKeepaliveMin, 10)
        var max = parseInt(root.draftKeepaliveMax, 10)
        var fail = parseInt(root.draftOfflineFailThreshold, 10)
        var timeout = parseInt(root.draftConnectTimeoutSec, 10)
        if (!(min > 0) || !(max > 0) || !(fail > 0) || !(timeout > 0)) {
            toast.flash("请填写大于 0 的整数")
            return
        }
        if (min >= max) {
            toast.flash("保活最小间隔必须小于最大间隔")
            return
        }
        var host = String(root.draftHost).trim()
        if (host.length === 0) {
            toast.flash("门户地址不能为空")
            return
        }

        app.setAutoLogin(root.draftAutoLogin)
        app.setRememberPassword(root.draftRememberPassword)
        app.config.setHost(host)
        app.config.setDiscoverAutoStart(root.draftDiscoverAutoStart)
        app.config.setDiscoverNickname(String(root.draftDiscoverNickname).trim())

        var ok = app.saveAdvancedSettings({
            "keepaliveMinSec": min,
            "keepaliveMaxSec": max,
            "offlineFailThreshold": fail,
            "connectTimeoutMs": timeout * 1000
        })
        if (!app.setSkipCertificateCheck(!root.draftStrictCertificates))
            ok = false
        if (!app.setOcrEnabled(root.draftOcrEnabled))
            ok = false
        if (!app.config.save())
            ok = false

        if (ok) {
            root.syncFromConfig()
            toast.flash("设置已保存")
        } else {
            toast.flash("部分设置保存失败")
        }
    }

    Component.onCompleted: root.syncFromConfig()

    Connections {
        target: root.hasBackend ? app.i18n : null
        function onLangChanged() { root.draftLang = app.i18n.lang }
    }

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
                onClicked: resetDialog.open()
            }
        }
    }

    Item { width: 1; height: 22 }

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
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.draftAutoLogin
                    autoToggle: false
                    onUserClicked: root.draftAutoLogin = !root.draftAutoLogin
                }
            }

            SettingRow {
                width: parent.width
                title: "记住校园网密码"
                detail: "密码经系统安全存储加密后保存在本机。"
                last: true

                Toggle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.draftRememberPassword
                    autoToggle: false
                    onUserClicked: root.draftRememberPassword = !root.draftRememberPassword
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
                AppInput {
                    id: hostInput
                    anchors.fill: parent
                    placeholderText: "nac.gdei.edu.cn"
                    onTextEdited: root.draftHost = text
                }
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

                    AppInput {
                        id: minInput
                        width: 78
                        inputMethodHints: Qt.ImhDigitsOnly
                        onTextEdited: root.draftKeepaliveMin = text
                    }
                    Txt { text: "至"; size: Theme.textSm; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
                    AppInput {
                        id: maxInput
                        width: 78
                        inputMethodHints: Qt.ImhDigitsOnly
                        onTextEdited: root.draftKeepaliveMax = text
                    }
                    Txt { text: "秒"; size: Theme.textSm; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            SettingRow {
                width: parent.width
                title: "离线判定"
                detail: "连续探测失败达到此次数后判定为离线。"
                controlWidth: 100

                AppInput {
                    id: failInput
                    anchors.fill: parent
                    inputMethodHints: Qt.ImhDigitsOnly
                    onTextEdited: root.draftOfflineFailThreshold = text
                }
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

                    AppInput {
                        id: timeoutInput
                        width: 90
                        inputMethodHints: Qt.ImhDigitsOnly
                        onTextEdited: root.draftConnectTimeoutSec = text
                    }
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
                    checked: root.draftDiscoverAutoStart
                    autoToggle: false
                    onUserClicked: root.draftDiscoverAutoStart = !root.draftDiscoverAutoStart
                }
            }

            SettingRow {
                width: parent.width
                title: "发现页昵称"
                detail: "其他节点在内网发现中看到的名字。"
                AppInput {
                    id: nicknameInput
                    anchors.fill: parent
                    placeholderText: "留空时显示设备名"
                    onTextEdited: root.draftDiscoverNickname = text
                }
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
                detail: "推荐保持开启。关闭后会接受无效证书，降低连接安全性。"

                Toggle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.draftStrictCertificates
                    autoToggle: false
                    onUserClicked: root.draftStrictCertificates = !root.draftStrictCertificates
                }
            }

            SettingRow {
                width: parent.width
                title: "本地验证码 OCR"
                detail: "在本机识别验证码，图片不会上传或访问外网。"

                Toggle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.draftOcrEnabled
                    autoToggle: false
                    onUserClicked: root.draftOcrEnabled = !root.draftOcrEnabled
                }
            }

            SettingRow {
                width: parent.width
                title: "受信任的 CA 证书"
                detail: root.hasBackend
                        ? "已导入 " + app.certificates.certificates.length + " 张证书；仅追加信任，不放宽校验。"
                        : "证书服务未就绪。"
                controlWidth: 110
                last: true

                Btn {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "管理证书"
                    enabled: root.hasBackend
                    onClicked: {
                        root.certMessage = ""
                        certDialog.open()
                    }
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
                    currentIndex: root.draftThemeMode
                    onSelected: function (index) {
                        root.draftThemeMode = index
                        if (root.hasBackend)
                            app.applyTheme(index)
                    }
                }
            }

            SettingRow {
                width: parent.width
                title: "日间配色"
                detail: "浅色模式下使用；五套方案即时生效。"
                controlWidth: 400
                visible: !Theme.isDark

                SegmentedTabs {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    items: ["A 云白", "B 暖砂", "C 冷灰", "D 青瓷", "E 藕粉"]
                    currentIndex: Theme.lightScheme
                    onSelected: function (index) {
                        if (root.hasBackend)
                            app.applyLightScheme(index)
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
                        if (root.hasBackend)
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
                    options: root.hasBackend
                             ? app.i18n.languages.map(function (item) { return item.name })
                             : ["简体中文", "繁體中文", "English", "日本語"]
                    selectedIndex: root.draftLang
                    onActivated: function (index) {
                        root.draftLang = index
                        if (root.hasBackend)
                            app.i18n.setLang(index)
                    }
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
                    text: root.hasBackend ? app.appVersion : "—"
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
                    text: root.hasBackend ? app.qtVersion : "—"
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

                Txt {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "LGPL-3.0"
                    size: Theme.textSm
                    weight: Font.Medium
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
                text: "设置保存在本机；主题与语言立即生效"
                size: Theme.textXs
                tone: "muted"
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Btn {
                    label: "取消"
                    onClicked: {
                        root.syncFromConfig()
                        toast.flash("已还原未保存的修改")
                    }
                }
                Btn {
                    label: "保存设置"
                    variant: "primary"
                    onClicked: root.saveAll()
                }
            }
        }

        Item { width: 1; height: 8 }
    }

    AppConfirm {
        id: resetDialog
        heading: "恢复默认设置？"
        message: "将复位全部网络、保活、发现与外观选项，并清除已保存的校园网账号和密码。本地设备台账会保留。"
        confirmText: "恢复默认"
        destructive: true
        onConfirmed: {
            if (!root.hasBackend)
                return
            var ok = app.config.resetToDefaults()
            app.i18n.setLang(0)
            app.applyTheme(0)
            root.syncFromConfig()
            toast.flash(ok ? "已恢复默认设置" : "恢复默认设置失败")
        }
    }

    Dialog {
        id: certDialog

        modal: true
        width: 560
        padding: 22
        closePolicy: Popup.CloseOnEscape
        anchors.centerIn: Overlay.overlay

        Overlay.modal: Rectangle { color: "#520F121C" }

        background: Rectangle {
            radius: Theme.radiusLg
            color: Theme.surface
            border.width: 1
            border.color: Theme.line
        }

        contentItem: Column {
            width: 516
            spacing: 10

            Txt {
                width: parent.width
                text: "受信任的 CA 证书"
                size: Theme.textLg
                weight: Font.DemiBold
            }

            Txt {
                width: parent.width
                text: "导入的证书只作为额外信任锚，不会关闭证书校验。过期证书可以移除。"
                size: Theme.textXs
                tone: "muted"
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: 168
                radius: Theme.radiusSm
                color: Theme.surface2
                border.width: 1
                border.color: Theme.line

                ListView {
                    anchors.fill: parent
                    anchors.margins: 10
                    clip: true
                    spacing: 6
                    model: root.hasBackend ? app.certificates.certificates : []

                    delegate: Item {
                        width: ListView.view.width
                        height: 42

                        Column {
                            anchors.left: parent.left
                            anchors.right: removeBtn.left
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Txt {
                                width: parent.width
                                text: modelData.subject
                                size: Theme.textSm
                                weight: Font.Medium
                                elide: Text.ElideRight
                            }
                            Txt {
                                width: parent.width
                                text: (modelData.expired ? "已过期 · " : "") + modelData.notAfter
                                size: Theme.textXs
                                tone: modelData.expired ? "warning" : "muted"
                                elide: Text.ElideRight
                            }
                        }

                        Btn {
                            id: removeBtn
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            label: "移除"
                            onClicked: app.certificates.removeByFingerprint(modelData.fingerprint)
                        }
                    }
                }

                Txt {
                    anchors.centerIn: parent
                    visible: root.hasBackend && app.certificates.certificates.length === 0
                    text: "尚未导入证书"
                    size: Theme.textSm
                    tone: "muted"
                }
            }

            Row {
                width: parent.width
                spacing: 8

                AppInput {
                    id: certPathInput
                    width: parent.width - 88
                    placeholderText: "PEM / DER 证书路径"
                }
                Btn {
                    width: 80
                    label: "导入"
                    variant: "primary"
                    onClicked: {
                        var code = app.certificates.importFromPath(certPathInput.text.trim())
                        root.certMessage = code === 0 ? "证书已导入"
                                        : code === 1 ? "无法读取文件"
                                        : code === 2 ? "不是有效证书"
                                        : "写入证书失败"
                        if (code === 0)
                            certPathInput.text = ""
                    }
                }
            }

            Txt {
                width: parent.width
                text: root.certMessage
                size: Theme.textXs
                tone: "muted"
                visible: root.certMessage.length > 0
            }

            Item {
                width: parent.width
                height: 6

                Btn {
                    anchors.right: parent.right
                    label: "关闭"
                    onClicked: certDialog.close()
                }
            }
        }
    }

    Toast { id: toast }
}
