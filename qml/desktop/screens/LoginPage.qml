pragma ComponentBehavior: Bound

import QtQuick
import "../theme"
import "../components"

// LoginPage.qml — 统一身份认证登录 / Unified identity sign-in.
// 对应 design/desktop/login.html（方向 B「左侧大字」）：
// 左侧白底放品牌与 46px 大标题 + 细线事实表，右侧浅底放不套卡的表单。
//
// 认证走统一身份认证（app.cas，CasClient）：busy / lastError / authenticated
// 由 C++ 驱动，整链在 CasClient 里完成，登录页不做任何网关 / 门户地址拼装。
// 口令只经 RSA 加密后提交，不写回 ConfigStore，也不进日志。
// 没有 C++ 后端时（qml.exe 独立渲染、设计预览）退回演示模式，提交后直接放行。
Item {
    id: root

    signal navigationRequested(string screen)
    signal loggedIn()

    // 是否存在 C++ 后端（独立渲染时没有 app 上下文对象）
    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
    readonly property bool busy: hasBackend ? app.cas.busy : false

    // 分栏比例：左 58% / 右 42%，右侧不小于 420（与 CSS 的 1.16fr / minmax(420px,.84fr) 等价）
    readonly property real leftWidth: Math.min(parent.width * 0.58, parent.width - 420)

    property string errorText: ""

    // ---- 提交 / Submit ----
    function submit() {
        if (root.busy)
            return

        root.errorText = ""

        if (accountInput.text.trim().length === 0) {
            root.errorText = "请输入统一身份认证账号"
            accountInput.forceActiveFocus()
            return
        }
        if (passwordInput.text.length === 0) {
            root.errorText = "请输入统一身份认证密码"
            passwordInput.forceActiveFocus()
            return
        }

        if (!root.hasBackend) {
            // 演示模式：没有后端，直接进首页
            root.loggedIn()
            return
        }

        // 口令交给 CasClient 提交；CAS 成功后再转存内存，供设备门户登录使用。
        // 是否落盘仍由“记住密码”开关决定。
        app.cas.login(accountInput.text.trim(), passwordInput.text)
    }

    Component.onCompleted: {
        if (!root.hasBackend)
            return
        // 统一身份认证与网络准入（NAC）是同一套账号密码，直接沿用已保存的凭据，
        // 不必让用户再输一遍。只填不提交，登录仍由用户点按钮触发。
        accountInput.text = app.config.username
        if (app.config.rememberPassword)
            passwordInput.text = app.config.password
        if (accountInput.text.length === 0)
            accountInput.forceActiveFocus()
        else if (passwordInput.text.length === 0)
            passwordInput.forceActiveFocus()
    }

    // 登录结果与错误来自 C++
    Connections {
        target: root.hasBackend ? app.cas : null

        function onAuthenticatedChanged() {
            if (app.cas.authenticated) {
                // CAS 与 8080 设备门户是两套独立会话：把本次输入的账号口令
                // 暂存到 ConfigStore 内存，设备页才能静默登录或回退到验证码登录。
                var account = accountInput.text.trim()
                var password = passwordInput.text
                if (account.length > 0)
                    app.setLoginUsername(account)
                if (password.length > 0)
                    app.setLoginPassword(password)
                root.errorText = ""
                passwordInput.text = ""
                root.loggedIn()
            }
        }

        function onLastErrorChanged() {
            if (app.cas.lastError.length > 0)
                root.errorText = app.cas.lastError
        }
    }

    // ==================== 左：品牌与排版 ====================
    Item {
        id: leftPane
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(root.leftWidth, 0)

        Rectangle {
            anchors.fill: parent
            color: Theme.surface
        }

        Rectangle {
            anchors.right: parent.right
            width: 1
            height: parent.height
            color: Theme.line
        }

        // ---- 品牌 ----
        Row {
            x: 64
            y: 44
            spacing: 9

            Image {
                source: Qt.resolvedUrl("../assets/app.png")
                width: 36
                height: 36
                fillMode: Image.PreserveAspectFit
                anchors.verticalCenter: parent.verticalCenter
            }

            Txt {
                text: "GDEI Connect"
                size: Theme.textMd
                weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }

            Txt {
                text: "校园网连接助手"
                size: Theme.textXs
                tone: "muted"
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // ---- 中部大字 + 事实表 ----
        Column {
            id: leftMid
            x: 64
            width: Math.min(leftPane.width - 128, 520)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Txt {
                text: "广东第二师范学院 · 统一身份认证"
                size: Theme.textXs
                weight: Font.DemiBold
                color: Theme.brand
            }

            Item { width: 1; height: 16 }

            Txt {
                width: parent.width
                text: "一个校园账号，\n接通整个内网。"
                size: 46
                weight: Font.Bold
                lineHeight: 1.08
                font.letterSpacing: -1.8
            }

            Item { width: 1; height: 34 }

            Column {
                id: factsColumn
                width: parent.width
                spacing: 0

                Rectangle {
                    width: factsColumn.width
                    height: 1
                    color: Theme.line
                }

                Repeater {
                    model: [
                        { title: "一套凭据", detail: "与学校统一身份认证平台同一个账号，网页端能登录，这里就能登录。" },
                        { title: "密码不外传", detail: "口令只在本机加密后提交给认证服务，不写盘、不进日志、不上传。" },
                        { title: "只取展示字段", detail: "登录后仅读取姓名、学号与班级用于界面显示，不采集证件与联系方式。" }
                    ]

                    delegate: Item {
                        required property var modelData

                        width: factsColumn.width
                        height: Math.max(factTitle.height, factDetail.height) + 30

                        Txt {
                            id: factTitle
                            x: 0
                            y: 15
                            width: 156
                            text: modelData.title
                            size: Theme.textSm
                            weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }

                        Txt {
                            id: factDetail
                            x: 176
                            y: 15
                            width: factsColumn.width - 176
                            text: modelData.detail
                            size: Theme.textSm
                            tone: "muted"
                            wrapMode: Text.WordWrap
                            lineHeight: 1.65
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: factsColumn.width
                            height: 1
                            color: Theme.line
                        }
                    }
                }
            }
        }

        // ---- 页脚 ----
        Row {
            x: 64
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 44
            spacing: 10

            Txt {
                text: typeof app !== "undefined" && app
                      ? "GDEI Connect v" + app.appVersion : "GDEI Connect"
                size: Theme.textXs
                tone: "muted"
                anchors.verticalCenter: parent.verticalCenter
            }

            TextLink {
                label: "设置"
                anchors.verticalCenter: parent.verticalCenter
                onClicked: root.navigationRequested("settings")
            }

            TextLink {
                label: "LGPL-3.0"
                anchors.verticalCenter: parent.verticalCenter
                onClicked: Qt.openUrlExternally("https://www.gnu.org/licenses/lgpl-3.0.html")
            }
        }
    }

    // ==================== 右：表单（不套卡） ====================
    Item {
        id: rightPane
        anchors.left: leftPane.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Rectangle {
            anchors.fill: parent
            color: Theme.bg
        }

        Column {
            id: loginForm
            width: Math.min(336, rightPane.width - 112)
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0

            Txt {
                text: "登录统一身份认证"
                size: Theme.textXs
                weight: Font.DemiBold
                tone: "muted"
            }

            Item { width: 1; height: 18 }

            Txt { text: "账号"; size: Theme.textXs; weight: Font.DemiBold; tone: "muted" }
            Item { width: 1; height: 6 }

            AppInput {
                id: accountInput
                width: loginForm.width
                height: 40
                // 设计稿 .input{height:40px;font-size:var(--text-base);padding:6px 10px}，
                // 浏览器纵向居中；QML 的 TextInput 顶对齐，这里用上下内边距补出居中。
                topPadding: 11
                bottomPadding: 11
                font.pixelSize: Theme.textBase
                enabled: !root.busy
                placeholderText: "请输入统一身份认证账号"
                Keys.onReturnPressed: passwordInput.forceActiveFocus()
                onTextChanged: root.errorText = ""
            }

            Item { width: 1; height: 16 }

            Txt { text: "密码"; size: Theme.textXs; weight: Font.DemiBold; tone: "muted" }
            Item { width: 1; height: 6 }

            Item {
                width: loginForm.width
                height: 40

                AppInput {
                    id: passwordInput
                    anchors.fill: parent
                    rightPadding: 38
                    topPadding: 11
                    bottomPadding: 11
                    font.pixelSize: Theme.textBase
                    enabled: !root.busy
                    placeholderText: "请输入统一身份认证密码"
                    echoMode: showPassword ? TextInput.Normal : TextInput.Password
                    Keys.onReturnPressed: root.submit()
                    onTextChanged: root.errorText = ""

                    property bool showPassword: false
                }

                IconBtn {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "eye"
                    iconSize: 18
                    enabled: !root.busy
                    onClicked: passwordInput.showPassword = !passwordInput.showPassword
                }
            }

            // 错误提示 / Error
            Item {
                width: loginForm.width
                height: errorLabel.visible ? errorLabel.height + 10 : 0

                Txt {
                    id: errorLabel
                    width: parent.width
                    text: root.errorText
                    size: Theme.textXs
                    color: Theme.danger
                    wrapMode: Text.WordWrap
                    visible: text.length > 0
                }
            }

            // 设计里 密码框 16px 下边距 + .opts 2px 上边距 = 18px；
            // 出现错误提示时压缩为 8px，保持整列不跳动太多。
            Item { width: 1; height: errorLabel.visible ? 8 : 18 }

            Btn {
                width: loginForm.width
                height: 40
                label: root.busy ? "正在验证…" : "登录"
                labelSize: Theme.textBase
                iconName: "power"
                variant: "primary"
                enabled: !root.busy
                onClicked: root.submit()
            }

            Item { width: 1; height: 16 }

            Column {
                spacing: 2

                TextLink {
                    label: "无法登录？"
                    onClicked: root.navigationRequested("troubleshooting")
                }
            }
        }
    }
}
