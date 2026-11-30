import QtQuick
import QtQuick.Window
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "theme"
import "components"
import "pages"

Window {
    id: root
    Theme { id: th }

    // 最小宽高保留窄屏竖屏可用；默认窗口按设备分级比例计算（见 Theme.defaultRatioW/H）。
    readonly property int minWindowWidth: th.dp(360)
    readonly property int minWindowHeight: th.dp(520)
    readonly property int availW: Screen.desktopAvailableWidth > 0 ? Screen.desktopAvailableWidth : 1280
    readonly property int availH: Screen.desktopAvailableHeight > 0 ? Screen.desktopAvailableHeight : 800

    // 默认窗口：手机 9:21；平板竖 3:4 / 横 4:3；桌面端默认 9:16 竖屏手机窗。
    // 尺寸由比例反推并夹到可用屏幕范围，用户仍可手动缩放。
    readonly property int defaultWindowHeight: {
        if (th.phone) return Math.min(availH, Math.round(availW * th.defaultRatioH / th.defaultRatioW));
        if (th.tablet) return availH;
        return Math.min(availH - th.dp(24), th.dp(760));
    }
    readonly property int defaultWindowWidth: {
        var w = Math.round(defaultWindowHeight * th.defaultRatioW / th.defaultRatioH);
        return Math.max(minWindowWidth, Math.min(w, availW - th.dp(24)));
    }

    width: defaultWindowWidth
    height: defaultWindowHeight
    minimumWidth: Math.min(minWindowWidth, availW)
    minimumHeight: Math.min(minWindowHeight, availH)
    visible: true
    color: th.window
    title: (app.i18n.dictionary["app.title"])

    // 全局字体：内置字体由 main.cpp 在启动时经 QFontDatabase 注册到应用数据库，
    // Theme.fontFamily 回退链按拉丁 / 简体 / 繁体 / 日语依次兜底，缺失字形顺延不崩溃。
    // Window（非 ApplicationWindow）没有 font 属性；字体由各组件统一使用 Theme.fontFamily。

    // 主框架常驻：未登录也可浏览公开页，导航栏始终可见。
    Loader {
        id: mainLoader
        anchors.fill: parent
        active: true
        sourceComponent: mainShellComponent
    }

    // 按需登录弹层：受保护操作触发后弹出，可取消返回浏览。
    Rectangle {
        id: loginMask
        anchors.fill: parent
        visible: app.session.loginPromptOpen
        color: th.overlay
        z: 10

        Loader {
            anchors.fill: parent
            active: loginMask.visible
            sourceComponent: LoginPage {}
        }
    }

    // 起始页：默认首页；`--page=N` 仅用于本地视觉走查（0…11），正常启动不传参。
    readonly property int initialPage: {
        var args = Qt.application.arguments;
        for (var i = 0; i < args.length; i++) {
            if (args[i].indexOf("--page=") === 0) {
                var n = parseInt(args[i].substring(7));
                return isNaN(n) ? 0 : Math.max(0, Math.min(11, n));
            }
        }
        return 0;
    }

    Component {
        id: mainShellComponent

        Item {
            id: shell
            anchors.fill: parent
            readonly property int tabHeight: tabBar.height
            // 进入设备详情页时携带的设备对象。
            property var selectedDevice: null

            // 全局状态横幅（规范 4.9 / 5.2）：断网、认证失败等全局提示，可关闭，
            // 状态变化时重新出现。
            property string bannerText: {
                if (!app.network.available)
                    return app.i18n.dictionary["layer.nicDown"];
                if (app.session.lastError && app.session.lastError.length > 0)
                    return app.i18n.dictionary[app.session.lastError];
                if (app.auth.state === 4 && app.auth.lastMessage && app.auth.lastMessage.length > 0)
                    return app.i18n.dictionary[app.auth.lastMessage];
                return "";
            }
            readonly property color bannerTint: !app.network.available ? th.danger
                                            : (app.session.lastError && app.session.lastError.length > 0) ? th.danger
                                            : th.warning
            readonly property string bannerIcon: !app.network.available ? "wifiOff"
                                          : (app.session.lastError && app.session.lastError.length > 0) ? "xmark"
                                          : "info"
            property bool bannerDismissed: false
            onBannerTextChanged: bannerDismissed = false

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Banner {
                    Layout.fillWidth: true
                    Layout.leftMargin: th.sp6
                    Layout.rightMargin: th.sp6
                    Layout.topMargin: th.sp6
                    message: shell.bannerText
                    tint: shell.bannerTint
                    iconName: shell.bannerIcon
                    visible: shell.bannerText.length > 0 && !shell.bannerDismissed
                    onDismissed: shell.bannerDismissed = true
                }

                StackLayout {
                    id: stack
                    currentIndex: root.initialPage
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: 0
                    Layout.minimumHeight: 0

                    onCurrentIndexChanged: {
                        // 事件记录子页可见时清除未读标记。
                        app.events.setEventPageVisible(currentIndex === 6);
                    }

                    // 0 首页（连接状态与上下线）
                    OverviewPage {
                    }
                    // 1 设备（单层「全部设备」列表，点击条目直接进详情）
                    DevicesPage {
                        onOpenDeviceRequested: function(device) {
                            shell.selectedDevice = device;
                            stack.currentIndex = 9;
                        }
                    }
                    // 2 发现（网络工具与链路信息）
                    DiscoverPage {
                        onOpenDiagnosticsRequested: stack.currentIndex = 4
                        onOpenLanDiscoveryRequested: stack.currentIndex = 10
                    }
                    // 3 我的（账号资料 + 余额流量 + 设置入口）
                    MinePage {
                        onOpenSettingsRequested: stack.currentIndex = 11
                    }

                    // 4 诊断（子页，父 Tab=发现）
                    Loader {
                        active: stack.currentIndex === 4
                        sourceComponent: DiagnosticsPage {
                            onBack: stack.currentIndex = 2
                        }
                    }
                    // 5 高级设置（子页，父 Tab=我的）
                    Loader {
                        active: stack.currentIndex === 5
                        sourceComponent: AdvancedSettingsPage {
                            onBack: stack.currentIndex = 3
                        }
                    }
                    // 6 事件记录（子页，父 Tab=我的）
                    Loader {
                        active: stack.currentIndex === 6
                        sourceComponent: EventLogPage {
                            onBack: stack.currentIndex = 3
                        }
                    }
                    // 7 系统日志（子页，父 Tab=我的）
                    Loader {
                        active: stack.currentIndex === 7
                        sourceComponent: LogPage {
                            onBack: stack.currentIndex = 3
                        }
                    }
                    // 8 关于（子页，父 Tab=我的）
                    Loader {
                        active: stack.currentIndex === 8
                        sourceComponent: AboutPage {
                            onBack: stack.currentIndex = 3
                        }
                    }
                    // 9 设备详情（子页，父 Tab=设备）
                    Loader {
                        active: stack.currentIndex === 9
                        sourceComponent: DeviceDetailPage {
                            device: shell.selectedDevice
                            onBack: stack.currentIndex = 1
                        }
                    }
                    // 10 内网发现（子页，父 Tab=发现）
                    Loader {
                        active: stack.currentIndex === 10
                        sourceComponent: LanDiscoveryPage {
                            onBack: stack.currentIndex = 2
                        }
                    }
                    // 11 设置（聚合子页，父 Tab=我的）
                    Loader {
                        active: stack.currentIndex === 11
                        sourceComponent: SettingsPage {
                            onBack: stack.currentIndex = 3
                            onOpenAdvancedRequested: stack.currentIndex = 5
                            onOpenAboutRequested: stack.currentIndex = 8
                            onOpenEventsRequested: stack.currentIndex = 6
                            onOpenLogRequested: stack.currentIndex = 7
                        }
                    }
                }

                AppTabBar {
                    id: tabBar
                    Layout.fillWidth: true
                    // 子页面高亮归属到父 Tab：9 设备；4/10 发现；5/6/7/8/11 我的。
                    currentIndex: stack.currentIndex === 9 ? 1
                                : stack.currentIndex === 4 || stack.currentIndex === 10 ? 2
                                : stack.currentIndex === 5 || stack.currentIndex === 6 || stack.currentIndex === 7 || stack.currentIndex === 8 || stack.currentIndex === 11 ? 3
                                : stack.currentIndex
                    onTabSelected: function(index) { stack.currentIndex = index; }
                }
            }

            // 门禁续做：按需登录后把用户带回被保护的页面继续原操作，不静默执行写操作。
            Connections {
                target: app.session
                function onPendingActionReady(actionKey) {
                    if (actionKey === "remote.open") stack.currentIndex = 1;
                    else if (actionKey === "settings.save") stack.currentIndex = 5;
                }
                // 登出后复位页面栈到概览，避免敏感页残留。
                function onSessionCleared() { stack.currentIndex = 0; }
            }

            Component.onCompleted: app.events.setEventPageVisible(stack.currentIndex === 6)
            Component.onDestruction: app.events.setEventPageVisible(false)
        }
    }

    ToastHost {
        bottomOffset: mainLoader.item ? mainLoader.item.tabHeight : 0
    }
}
