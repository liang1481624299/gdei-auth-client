import QtQuick
import "../theme"
import "../state"
import "../components"

// AccountPage.qml — 账户与资料 / Account and profile.
// 对应 design/desktop/account.html：左侧资料卡 + 右侧个人资料/登录与安全。
AppShell {
    id: root

    current: "account"
    pageTitle: "账户与资料"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    // 身份与登录态都取统一身份认证（CAS）：登录页现在走 CAS，不再走 captive 会话，
    // 因此这里读 app.cas 而不是 app.session，否则会与登录页状态不一致。
    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
    readonly property bool loggedIn: hasBackend ? app.cas.authenticated : false

    // 身份优先取统一身份认证（CAS）的资料；拿不到就退回真实登录账号，不编造。
    // CAS 的 userId 是学号、userName 是姓名（docs/CAS-PORTAL.md §4.1）。
    readonly property var profile: hasBackend ? app.cas.profile : ({})
    readonly property bool casLoggedIn: hasBackend ? app.cas.authenticated : false
    readonly property bool casBusy: hasBackend ? app.cas.busy : false
    readonly property string casError: hasBackend ? app.cas.lastError : ""
    readonly property string accountId: hasBackend ? String(app.config.username || "") : ""
    readonly property string displayName: {
        var n = profile && profile["name"] ? String(profile["name"]).trim() : ""
        return n.length > 0 ? n : root.accountId
    }
    readonly property string initial: displayName.length > 0 ? displayName.charAt(0) : "·"
    readonly property string studentId: profile && profile["studentId"]
                                        ? String(profile["studentId"]).trim() : ""
    readonly property string college: profile && profile["college"]
                                     ? String(profile["college"]).trim() : ""
    readonly property string classText: profile && profile["className"]
                                     ? String(profile["className"]).trim() : ""

    function casLogin() {
        if (!root.hasBackend)
            return
        app.cas.login(casAccount.text, casPassword.text)
    }

    Connections {
        target: root.hasBackend ? app.cas : null

        function onAuthenticatedChanged() {
            // 成功后立刻清掉界面上的口令输入。
            if (app.cas.authenticated)
                casPassword.text = ""
        }
    }

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "账户与资料"
            subtitle: "管理校园账号、本机登录状态与内网展示资料。"

            Btn {
                label: root.loggedIn ? "退出登录" : "登录"
                variant: root.loggedIn ? "default" : "primary"
                onClicked: {
                    if (root.loggedIn)
                        signOutDialog.open()
                    else
                        root.navigationRequested("login")
                }
            }
        }
    }

    Item { width: 1; height: 22 }

    Row {
        width: parent.width
        spacing: 20

        // ---- 左栏 ----
        Column {
            width: 280
            spacing: 16

            // 资料卡
            Rectangle {
                width: parent.width
                height: profileColumn.implicitHeight + 48
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: profileColumn
                    x: 24
                    y: 24
                    width: parent.width - 48
                    spacing: 0

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 72
                        height: 72
                        radius: 36
                        color: Theme.brandSoft

                        Txt {
                            anchors.centerIn: parent
                            text: root.initial
                            size: 28
                            weight: Font.DemiBold
                            color: Theme.brandHover
                        }
                    }

                    Item { width: 1; height: 12 }

                    Txt {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.displayName.length > 0 ? root.displayName : "未登录"
                        size: Theme.textLg
                        weight: Font.DemiBold
                    }

                    Item { width: 1; height: 4 }

                    Txt {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.studentId.length > 0
                              ? root.studentId
                              : (root.accountId.length > 0 ? root.accountId : "—")
                        size: Theme.textSm
                        tone: "muted"
                    }

                    Item { width: 1; height: 12 }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 6

                        Badge { label: root.loggedIn ? "已认证" : "未登录" }
                        Badge {
                            // 学院/专业需等资料解析落地后才有真实值，先不显示，避免编造。
                            visible: root.college.length > 0
                            label: root.college
                            variant: "blue"
                        }
                    }

                    Item { width: 1; height: 18 }

                    Btn {
                        width: parent.width
                        label: "编辑个人资料"
                        onClicked: toast.flash("个人资料已保存 · 演示原型")
                    }
                }
            }

            // 校园账号
            Rectangle {
                width: parent.width
                height: accountColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: accountColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 18

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "校园账号"; size: Theme.textSm; weight: Font.DemiBold }
                        Icon { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; name: "shield"; iconSize: 18; tint: Theme.success }
                    }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow { width: parent.width; label: "账号类型"; value: "学校统一身份" }
                        InfoRow { width: parent.width; label: "门户状态"; value: "在线"; valueColor: Theme.success }
                        InfoRow {
                            width: parent.width
                            label: "应用会话"
                            value: root.loggedIn ? "已登录" : "未登录"
                            valueColor: root.loggedIn ? Theme.success : Theme.muted
                        }                        InfoRow { width: parent.width; label: "上次登录"; value: "今天 13:42" }
                    }
                }
            }
        }

        // ---- 右栏 ----
        Column {
            width: parent.width - 300
            spacing: 18

            // 安全横幅
            Rectangle {
                width: parent.width
                height: 62
                radius: Theme.radius
                color: Theme.successSoft
                border.width: 1
                border.color: Theme.successBorder

                Row {
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Icon { name: "shield"; iconSize: 18; tint: Theme.success; anchors.verticalCenter: parent.verticalCenter }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Txt { text: "凭据已加密存储"; size: Theme.textSm; weight: Font.DemiBold }
                        Txt {
                            text: "密码仅保存在本机，Windows 下使用 DPAPI 保护，不会发送给其他校园网节点。"
                            size: Theme.textXs
                            tone: "muted"
                        }
                    }
                }
            }

            // 个人资料
            SettingsCard {
                width: parent.width
                title: "个人资料"
                subtitle: "这些信息用于在内网发现中向其他节点展示。"

                SettingRow {
                    width: parent.width
                title: "昵称"
                    detail: "其他已认证设备可以看到"
                    AppInput {
                        anchors.fill: parent
                        text: root.hasBackend ? app.lanDiscovery.nickname : ""
                        onEditingFinished: if (root.hasBackend) app.lanDiscovery.setNickname(text)
                    }
                }

                SettingRow {
                    width: parent.width
                title: "学院"
                    detail: "学校统一账号资料"
                    AppInput { anchors.fill: parent; text: root.college; readOnly: true }
                }

                SettingRow {
                    width: parent.width
                title: "班级"
                    detail: "用于同班可见性匹配，暂未接入学校数据"
                    AppInput { anchors.fill: parent; text: root.classText; readOnly: true }
                }

                SettingRow {
                    width: parent.width
                title: "本机设备名称"
                    detail: "在内网发现中显示"
                    AppInput { anchors.fill: parent; text: AppState.deviceName }
                }

                Item {
                    width: parent.width
                    height: 60

                    Row {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 18
                        spacing: 8

                        Btn { label: "取消" }
                        Btn {
                            label: "保存资料"
                            variant: "primary"
                            onClicked: toast.flash("个人资料已保存 · 演示原型")
                        }
                    }
                }
            }

            // 统一身份认证 / CAS：填真实姓名与学号
            SettingsCard {
                width: parent.width
                title: "统一身份认证"
                subtitle: "与校园网账号是两套凭据；登录后仅在本机显示姓名与学号，资料不落盘。"

                // ---- 已认证：展示身份 ----
                Column {
                    width: parent.width
                    spacing: 0
                    visible: root.casLoggedIn

                    Item { width: 1; height: 10 }
                    InfoRow {
                        width: parent.width
                        label: "姓名"
                        value: root.displayName.length > 0 ? root.displayName : "—"
                    }
                    InfoRow {
                        width: parent.width
                        label: "学号"
                        value: root.studentId.length > 0 ? root.studentId : "—"
                    }
                    InfoRow {
                        width: parent.width
                        label: "班级"
                        value: root.classText.length > 0 ? root.classText : "—"
                    }
                    Item { width: 1; height: 10 }
                }

                // ---- 未认证：账号 + 密码 ----
                Column {
                    width: parent.width
                    spacing: 0
                    visible: !root.casLoggedIn

                    // 与网络准入（NAC）同一套凭据，沿用已保存的账号密码。
                    Component.onCompleted: {
                        if (!root.hasBackend)
                            return
                        casAccount.text = app.config.username
                        if (app.config.rememberPassword)
                            casPassword.text = app.config.password
                    }

                    Item { width: 1; height: 10 }

                    Txt { text: "统一身份认证账号"; size: Theme.textXs; weight: Font.DemiBold; tone: "muted" }
                    Item { width: 1; height: 6 }
                    AppInput {
                        id: casAccount
                        width: parent.width
                        height: 34
                        enabled: !root.casBusy
                        placeholderText: "请输入统一身份认证账号"
                        Keys.onReturnPressed: casPassword.forceActiveFocus()
                    }

                    Item { width: 1; height: 12 }

                    Txt { text: "密码"; size: Theme.textXs; weight: Font.DemiBold; tone: "muted" }
                    Item { width: 1; height: 6 }
                    AppInput {
                        id: casPassword
                        width: parent.width
                        height: 34
                        enabled: !root.casBusy
                        echoMode: TextInput.Password
                        placeholderText: "请输入统一身份认证密码"
                        Keys.onReturnPressed: root.casLogin()
                    }

                    Item { width: 1; height: 10 }
                }

                Txt {
                    width: parent.width
                    text: root.casError
                    size: Theme.textXs
                    color: Theme.danger
                    wrapMode: Text.WordWrap
                    visible: text.length > 0
                }

                Item { width: 1; height: 10 }

                Btn {
                    label: root.casBusy ? "正在验证…"
                                        : (root.casLoggedIn ? "重新获取资料" : "验证身份")
                    variant: "primary"
                    enabled: !root.casBusy
                    onClicked: {
                        if (root.casLoggedIn)
                            app.cas.refreshProfile()
                        else
                            root.casLogin()
                    }
                }

                Item { width: 1; height: 12 }
            }

            // 登录与安全
            SettingsCard {
                width: parent.width
                title: "登录与安全"
                subtitle: "修改学校密码请前往学校统一身份认证平台。"

                SettingRow {
                    width: parent.width
                title: "记住校园网密码"
                    detail: "使用系统安全存储保存，仅限当前设备。"

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: root.hasBackend ? app.config.rememberPassword
                                                 : AppState.rememberPassword
                        onCheckedChanged: {
                            if (root.hasBackend)
                                app.setRememberPassword(checked)
                            else
                                AppState.rememberPassword = checked
                        }
                    }
                }

                SettingRow {
                    width: parent.width
                title: "自动登录"
                    detail: "启动客户端后自动完成校园网认证。"

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: root.hasBackend ? app.config.autoLogin : AppState.autoLogin
                        onCheckedChanged: {
                            if (root.hasBackend)
                                app.setAutoLogin(checked)
                            else
                                AppState.autoLogin = checked
                        }
                    }
                }

                SettingRow {
                    width: parent.width
                title: "修改学校密码"
                    detail: "本客户端不提供学校账号改密入口。"
                    last: true
                    controlWidth: 160

                    Btn {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: "前往学校平台 ↗"
                        onClicked: toast.flash("演示原型 · 请前往学校统一认证平台")
                    }
                }
            }
        }
    }

    Toast { id: toast }

    AppConfirm {
        id: signOutDialog
        title: "退出登录？"
        message: "将清除本机的统一身份认证会话与已获取的姓名、学号。不调用学校单点退出，也不影响校园网连接本身。"
        confirmText: "确认退出"
        onConfirmed: {
            // 只清本机 CAS 会话与资料：口令本来就没落盘，无需清理。
            if (root.hasBackend)
                app.cas.clearSession()
            root.navigationRequested("login")
        }
    }
}
