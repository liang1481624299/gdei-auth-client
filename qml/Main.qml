import QtQuick
import QtQuick.Window
import "desktop/theme"
import "desktop/components"

// Main.qml — 桌面版入口 / Desktop entry point.
// 固定 1280×800 桌面窗口；界面全部由 qml/desktop/ 下的 QML 提供。
// 本文件不依赖 C++ 注入即可独立渲染：插件在电脑上出图就是直接加载它、
// 调 devShow(screen, state) 再截图。
Window {
    id: root

    width: 1280
    height: 800
    minimumWidth: 1280
    minimumHeight: 800
    maximumWidth: 1280
    maximumHeight: 800
    visible: true
    title: "GDEI Connect"
    color: Theme.bg

    // 独立出图 / 设计走查：qml.exe qml/Main.qml --dark --scheme=1
    // Standalone preview: force dark and a scheme without the C++ backend.
    Component.onCompleted: {
        var args = Qt.application.arguments
        if (args.indexOf("--dark") >= 0)
            Theme.forceDark = true
        for (var i = 0; i < args.length; ++i) {
            if (args[i].indexOf("--scheme=") === 0) {
                Theme.previewScheme = parseInt(args[i].substring(9), 10)
            } else if (args[i].indexOf("--light-scheme=") === 0) {
                Theme.previewLightScheme = parseInt(args[i].substring(15), 10)
            } else if (args[i].indexOf("--screen=") === 0) {
                var screen = args[i].substring(9)
                if (pagePaths[screen])
                    currentScreen = screen
            }
        }
    }

    // ---- 路由表 / Route table ----
    readonly property var pagePaths: ({
        "home":            "desktop/screens/HomePage.qml",
        "devices":         "desktop/screens/DevicesPage.qml",
        "device-detail":   "desktop/screens/DeviceDetailPage.qml",
        "discover":        "desktop/screens/DiscoverPage.qml",
        "account":         "desktop/screens/AccountPage.qml",
        "diagnostics":     "desktop/screens/DiagnosticsPage.qml",
        "logs":            "desktop/screens/LogsPage.qml",
        "settings":        "desktop/screens/SettingsPage.qml",
        "login":           "desktop/screens/LoginPage.qml",
        "troubleshooting": "desktop/screens/TroubleshootingPage.qml"
    })

    readonly property var pageTitles: ({
        "home": "控制台",
        "devices": "设备管理",
        "device-detail": "设备详情",
        "discover": "内网发现",
        "account": "账户与资料",
        "diagnostics": "网络诊断",
        "logs": "日志与事件",
        "settings": "设置",
        "login": "登录",
        "troubleshooting": "排查指南"
    })

    // 首屏为登录页：进入应用前先做统一身份认证；登录成功后由 loggedIn() 跳 home。
    // Login is the entry screen: authenticate before entering the app; the page's
    // loggedIn() signal navigates to home.
    property string currentScreen: "login"
    property string pendingState: ""

    function navigate(screen) {
        if (!pagePaths[screen] || screen === currentScreen)
            return
        currentScreen = screen
    }

    // ---- 出图入口 / Dev screenshot hook ----
    // screen：设计文件名去掉 .html（如 "home"）；state：状态名，默认状态传 ""。
    function devShow(screen, state) {
        if (!pagePaths[screen])
            return
        pendingState = state === undefined || state === null ? "" : String(state)
        if (screen === currentScreen) {
            applyState()
        } else {
            currentScreen = screen
        }
    }

    // 把状态名交给页面：支持 pageState（设备/诊断/日志）与 settingsSection。
    function applyState() {
        var item = pageLoader.item
        if (!item)
            return
        if ("pageState" in item && pendingState.length > 0)
            item.pageState = pendingState
        if ("activeSection" in item && pendingState.length > 0)
            item.activeSection = pendingState
    }

    // 内置中文字体注册（Noto Sans SC，随包打包）
    FontSetup {
        id: fontSetup
        visible: false
    }

    Loader {
        id: pageLoader
        anchors.fill: parent
        source: Qt.resolvedUrl(root.pagePaths[root.currentScreen])

        onLoaded: {
            if (!item)
                return
            if (item.hasOwnProperty("navigationRequested"))
                item.navigationRequested.connect(root.navigate)
            if (item.hasOwnProperty("loggedIn"))
                item.loggedIn.connect(function () { root.navigate("home") })
            root.applyState()
        }
    }
}
