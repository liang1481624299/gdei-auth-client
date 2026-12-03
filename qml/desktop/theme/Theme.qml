pragma Singleton
// Theme.qml — 桌面版设计令牌 / Desktop design tokens.
// 取值来自 design/desktop/tokens.css 与 app.css，QML 侧不写死颜色与字号。
import QtQuick

QtObject {
    id: theme

    // ---- 颜色 / Colors ----
    readonly property color bg: "#FAFAF9"
    readonly property color surface: "#FFFFFF"
    readonly property color surface2: "#F4F4F5"
    readonly property color surface3: "#ECECEE"
    readonly property color railBg: "#F5F5F4"
    readonly property color text: "#18181B"
    readonly property color muted: "#5F5F68"
    readonly property color faint: "#666670"
    readonly property color navIdle: "#55555E"
    readonly property color line: "#E4E4E7"
    readonly property color lineStrong: "#D4D4D8"
    readonly property color brand: "#2563EB"
    readonly property color brandHover: "#1D4ED8"
    readonly property color brandSoft: "#EFF5FF"
    readonly property color brandSoftStrong: "#E7EFFD"
    readonly property color brandBorder: "#D8E3F8"
    readonly property color success: "#15803D"
    readonly property color successSoft: "#EFFAF3"
    readonly property color warning: "#B45309"
    readonly property color warningSoft: "#FFF7ED"
    readonly property color danger: "#C43235"
    readonly property color dangerSoft: "#FFF1F1"
    readonly property color dangerBorder: "#F0C8CA"
    readonly property color avatarBg: "#E4EBF7"
    readonly property color avatarText: "#315CA8"
    readonly property color deviceIconText: "#52525B"
    readonly property color rowHover: "#F8FAFD"
    readonly property color rowLine: "#F0F0F1"
    readonly property color tableHead: "#FAFAFB"
    readonly property color heroHalo: "#F8FAFD"
    readonly property color heroRing: "#F0F4F9"
    readonly property color heroSignalBg: "#F3FAF5"
    readonly property color scoreBar: "#DCEFE3"
    readonly property color trackOff: "#D4D4D8"
    readonly property color overlay: "#520F121C"
    readonly property color cardHoverBorder: "#C7D7F6"
    readonly property color loginPanelBg: "#F4F7FC"

    // ---- 圆角 / Radius ----
    readonly property int radiusSm: 6
    readonly property int radius: 10
    readonly property int radiusLg: 14
    readonly property int radiusNav: 7
    readonly property int radiusCtl: 7

    // ---- 字号 / Type scale ----
    readonly property int textXs: 11
    readonly property int textSm: 12
    readonly property int textBase: 13
    readonly property int textMd: 14
    readonly property int textLg: 18
    readonly property int textXl: 24
    readonly property int textDisplay: 34

    readonly property string fontFamily: preferredFont.length > 0
        ? preferredFont + ", Microsoft YaHei UI, Microsoft YaHei, PingFang SC, sans-serif"
        : "Microsoft YaHei UI, Microsoft YaHei, PingFang SC, Noto Sans SC, sans-serif"
    readonly property string monoFamily: "Cascadia Mono, Consolas, monospace"

    // 内置字体族名：由 main.cpp 或 FontLoader 注册后填入，空则退回系统字体。
    property string preferredFont: ""

    // ---- 尺寸 / Metrics ----
    readonly property int railWidth: 216
    readonly property int topbarHeight: 64
    readonly property int statusbarHeight: 28
    readonly property int brandHeight: 92
    readonly property int contentPaddingTop: 26
    readonly property int contentPaddingX: 30
    readonly property int contentPaddingBottom: 40
    readonly property int contentMaxWidth: 1280
    readonly property int pageHeadGap: 22

    // ---- 动效 / Motion ----
    readonly property int durFast: 120
    readonly property int dur: 180
    readonly property int durSheet: 280
}
