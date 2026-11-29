import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "../components"

// 设置（新聚合页）—— 收拢外观 / 语言 / 基础偏好 / 记录 / 高级 / 关于入口。
// Settings: consolidated appearance, language, preferences, records, advanced and about entries.
// 范围：只做展示与入口收拢；后端 C++、认证发包、P2P 逻辑不动。
// 系统日志为普通用户隐藏入口，本页不展示；诊断工具归发现栏，不在此页。
PageScaffold {
    id: root
    Theme { id: th }

    signal openAdvancedRequested()
    signal openAboutRequested()
    signal openEventsRequested()
    signal openLogRequested()

    title: "settings.title"
    subtitle: "settings.subtitle"
    showBack: true
    contentMaxWidth: th.dp(720)

    function localized(key) { return app.i18n.localize(key); }

    // ── 外观 ──
    BaseCard {
        Layout.fillWidth: true
        title: root.localized("theme.title")

        SettingRow {
            Layout.fillWidth: true
            title: root.localized("theme.title")
            description: root.localized("theme.hint")
            leadingIcon: "sun"
            ThemeSelector { }
        }
    }

    // ── 语言 ──
    BaseCard {
        Layout.fillWidth: true
        title: root.localized("lang.title")

        SettingRow {
            Layout.fillWidth: true
            title: root.localized("lang.title")
            description: root.localized("lang.hint")
            leadingIcon: "globe"
            LangSelector { }
        }
    }

    // ── 基础偏好 ──
    BaseCard {
        Layout.fillWidth: true
        title: root.localized("settings.prefGroup")

        SettingRow {
            Layout.fillWidth: true
            title: root.localized("action.autoLogin")
            leadingIcon: "power"
            iconContainer: true
            BaseSwitch {
                checked: app.config.autoLogin
                onToggled: app.setAutoLogin(this.checked)
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: th.border }
        SettingRow {
            Layout.fillWidth: true
            title: root.localized("action.remember")
            leadingIcon: "shield"
            iconContainer: true
            BaseSwitch {
                checked: app.config.rememberPassword
                onToggled: app.setRememberPassword(this.checked)
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: th.border }
        SettingRow {
            Layout.fillWidth: true
            title: root.localized("action.ocrCaptcha")
            description: root.localized("help.ocrCaptcha")
            leadingIcon: "refresh"
            iconContainer: true
            BaseSwitch {
                checked: app.config.ocrEnabled
                onToggled: app.setOcrEnabled(this.checked)
            }
        }
    }

    // ── 记录（普通用户可见事件记录；系统日志隐藏，不在此列）──
    BaseCard {
        Layout.fillWidth: true
        title: root.localized("discover.logGroup")

        NavEntryRow {
            title: root.localized("events.title")
            iconName: "bell"
            badge: true
            onClicked: root.openEventsRequested()
        }
    }

    // ── 高级与关于 ──
    BaseCard {
        Layout.fillWidth: true
        title: root.localized("settings.systemGroup")

        NavEntryRow {
            title: root.localized("section.advanced")
            iconName: "slider"
            onClicked: root.openAdvancedRequested()
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: th.border }
        NavEntryRow {
            title: root.localized("about.title")
            iconName: "info"
            onClicked: root.openAboutRequested()
        }
    }
}
