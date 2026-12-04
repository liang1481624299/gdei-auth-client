pragma Singleton
// Theme.qml — 桌面版设计令牌 / Desktop design tokens.
// 浅色为当前线上取值；深色提供 A–E 五套方案，业务 QML 只引用 Theme.*。
// Light values match the shipped UI; dark ships five schemes (A–E).
// 方案取值与 docs/DESKTOP-DARK-THEME.md 一一对应，禁止在业务 QML 写死颜色。
import QtQuick

QtObject {
    id: theme

    // ---- 外观 / Appearance ----
    // 是否存在 C++ 后端（qml.exe 独立渲染时没有 app 上下文）。
    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
                                       && app.config !== undefined

    // QML 侧覆盖：-1 不覆盖；0/1/2 与 ConfigStore::themeMode 对齐；方案 0–4 对应 A–E。
    // QML-side overrides: -1 = defer to config; mode 0/1/2 mirrors ConfigStore::themeMode.
    property int previewMode: -1
    property int previewScheme: -1
    property bool forceDark: false

    readonly property int mode: previewMode >= 0
                                ? previewMode
                                : (hasBackend ? app.config.themeMode : 0)
    readonly property bool systemDark: hasBackend ? app.config.systemDark() : false
    readonly property bool isDark: forceDark
                                   || (mode === 2 ? true : mode === 1 ? false : systemDark)
    readonly property int darkScheme: previewScheme >= 0
                                      ? previewScheme
                                      : (hasBackend && app.config.darkScheme !== undefined
                                         ? app.config.darkScheme : 0)

    // ---- 暗色方案 / Dark palettes（47 个语义令牌） ----
    readonly property var _schemes: [
        // A 暖石墨 · 皇家蓝
        {
            bg: "#141413", railBg: "#171716", surface: "#1C1C1A", surface2: "#242422", surface3: "#2C2C29",
            rowHover: "#222220", rowLine: "#262624", tableHead: "#1F1F1D", trackOff: "#3E3E3A", text: "#ECECE7",
            muted: "#A6A69E", faint: "#8C8C84", navIdle: "#B8B8B0", deviceIconText: "#A6A69E", line: "#2E2E2B",
            lineStrong: "#55554F", brand: "#4C8DFF", brandHover: "#7DB2FF", brandSoft: "#1B2B49", brandSoftStrong: "#22375E",
            brandBorder: "#3D5F96", cardHoverBorder: "#3D5F96", avatarBg: "#24314A", avatarText: "#B7CDFF", success: "#4ADE80",
            successSoft: "#17301F", successBorder: "#274B33", warning: "#FBBF24", warningSoft: "#33270F", danger: "#FF7B7B",
            dangerSoft: "#3A1B1E", dangerBorder: "#5A2B2E", heroHalo: "#1F1F1D", heroRing: "#2B2B28", heroSignalBg: "#16271C",
            scoreBar: "#1D3A29", chartBarIdle: "#2B4470", loginPanelBg: "#161615", overlay: "#A6000000", overlaySoft: "#99000000",
            switchKnob: "#FFFFFF", solidFg: "#101626", solidBtnHover: "#FFFFFF", segmentSelected: "#2C2C29", railField: "#212120",
            navCounterBg: "#242422", activityLine: "#262624"
        },
        // B 冷岩灰 · 天青蓝
        {
            bg: "#0E1116", railBg: "#11151B", surface: "#161B22", surface2: "#1D242D", surface3: "#252E39",
            rowHover: "#1B222B", rowLine: "#222A34", tableHead: "#131920", trackOff: "#3B4652", text: "#E6EDF3",
            muted: "#9BA7B4", faint: "#7D8996", navIdle: "#B1BCC8", deviceIconText: "#9BA7B4", line: "#262E38",
            lineStrong: "#46525F", brand: "#38BDF8", brandHover: "#7DD3FC", brandSoft: "#12304A", brandSoftStrong: "#163E58",
            brandBorder: "#1E5A7A", cardHoverBorder: "#1E5A7A", avatarBg: "#1C2A3A", avatarText: "#A9D6FF", success: "#56D364",
            successSoft: "#15301F", successBorder: "#1F4A2D", warning: "#E3B341", warningSoft: "#332912", danger: "#FF7B72",
            dangerSoft: "#3A1A1E", dangerBorder: "#5C2A2B", heroHalo: "#1A222C", heroRing: "#26303B", heroSignalBg: "#13251B",
            scoreBar: "#173322", chartBarIdle: "#1B3E54", loginPanelBg: "#0E1116", overlay: "#A6000000", overlaySoft: "#99000000",
            switchKnob: "#FFFFFF", solidFg: "#07131F", solidBtnHover: "#FFFFFF", segmentSelected: "#252E39", railField: "#1A2129",
            navCounterBg: "#1D242D", activityLine: "#222A34"
        },
        // C OLED 纯黑 · 电光蓝
        {
            bg: "#000000", railBg: "#050506", surface: "#0C0C0E", surface2: "#151518", surface3: "#1E1E22",
            rowHover: "#121216", rowLine: "#1B1B1F", tableHead: "#101013", trackOff: "#3A3A40", text: "#F5F5F7",
            muted: "#A0A0A8", faint: "#808088", navIdle: "#C4C4CC", deviceIconText: "#A0A0A8", line: "#232327",
            lineStrong: "#4A4A52", brand: "#3B82F6", brandHover: "#60A5FA", brandSoft: "#10203A", brandSoftStrong: "#172B4D",
            brandBorder: "#2A4A7F", cardHoverBorder: "#2A4A7F", avatarBg: "#16233A", avatarText: "#9EC5FF", success: "#22C55E",
            successSoft: "#0C2414", successBorder: "#1C432A", warning: "#F59E0B", warningSoft: "#2A1F08", danger: "#FF6B6B",
            dangerSoft: "#2A1012", dangerBorder: "#5A2024", heroHalo: "#101013", heroRing: "#24242A", heroSignalBg: "#0B2413",
            scoreBar: "#0F2E18", chartBarIdle: "#1B3A66", loginPanelBg: "#000000", overlay: "#B3000000", overlaySoft: "#A6000000",
            switchKnob: "#FFFFFF", solidFg: "#061020", solidBtnHover: "#FFFFFF", segmentSelected: "#1E1E22", railField: "#111114",
            navCounterBg: "#151518", activityLine: "#1B1B1F"
        },
        // D 深海蓝 · 冰蓝
        {
            bg: "#0A1020", railBg: "#0D1526", surface: "#111A2E", surface2: "#18233A", surface3: "#202D47",
            rowHover: "#162138", rowLine: "#1C2942", tableHead: "#0E1626", trackOff: "#394A66", text: "#E8EDF7",
            muted: "#A3B0C7", faint: "#7F8DA5", navIdle: "#B7C3D8", deviceIconText: "#A3B0C7", line: "#22304A",
            lineStrong: "#43546F", brand: "#5B9DFF", brandHover: "#8FBCFF", brandSoft: "#142A4A", brandSoftStrong: "#1B355C",
            brandBorder: "#2F5285", cardHoverBorder: "#2F5285", avatarBg: "#1C2F50", avatarText: "#B7D2FF", success: "#4ADE80",
            successSoft: "#12281D", successBorder: "#234A33", warning: "#FBBF24", warningSoft: "#2C2410", danger: "#FF7B7B",
            dangerSoft: "#341A20", dangerBorder: "#5C2B33", heroHalo: "#162138", heroRing: "#26334D", heroSignalBg: "#13271E",
            scoreBar: "#183425", chartBarIdle: "#2A4A78", loginPanelBg: "#0A1020", overlay: "#A6000000", overlaySoft: "#99000000",
            switchKnob: "#FFFFFF", solidFg: "#081326", solidBtnHover: "#FFFFFF", segmentSelected: "#202D47", railField: "#172238",
            navCounterBg: "#18233A", activityLine: "#1C2942"
        },
        // E 靛夜 · 紫罗兰
        {
            bg: "#100E15", railBg: "#14111B", surface: "#191620", surface2: "#211D2B", surface3: "#2A2536",
            rowHover: "#1F1B29", rowLine: "#262133", tableHead: "#16131C", trackOff: "#3E384B", text: "#EEEAF5",
            muted: "#A9A1B8", faint: "#8B8299", navIdle: "#C0B8CD", deviceIconText: "#A9A1B8", line: "#2C2738",
            lineStrong: "#4C4559", brand: "#8B7CF6", brandHover: "#B5A6FF", brandSoft: "#2A2048", brandSoftStrong: "#352A5C",
            brandBorder: "#4C3B7A", cardHoverBorder: "#4C3B7A", avatarBg: "#2A2350", avatarText: "#C9BFFF", success: "#4ADE80",
            successSoft: "#18301F", successBorder: "#244C33", warning: "#FBBF24", warningSoft: "#342810", danger: "#FF7B7B",
            dangerSoft: "#35191E", dangerBorder: "#5A2B31", heroHalo: "#1D1926", heroRing: "#2B2639", heroSignalBg: "#14281E",
            scoreBar: "#193326", chartBarIdle: "#3B3168", loginPanelBg: "#100E15", overlay: "#A6000000", overlaySoft: "#99000000",
            switchKnob: "#FFFFFF", solidFg: "#120E20", solidBtnHover: "#FFFFFF", segmentSelected: "#2A2536", railField: "#1F1B29",
            navCounterBg: "#211D2B", activityLine: "#262133"
        }
    ]
    readonly property var _pal: _schemes[Math.max(0, Math.min(4, darkScheme))]

    // ---- 颜色 / Colors ----
    readonly property color bg: isDark ? _pal.bg : "#FAFAF9"
    readonly property color railBg: isDark ? _pal.railBg : "#F5F5F4"
    readonly property color surface: isDark ? _pal.surface : "#FFFFFF"
    readonly property color surface2: isDark ? _pal.surface2 : "#F4F4F5"
    readonly property color surface3: isDark ? _pal.surface3 : "#ECECEE"
    readonly property color rowHover: isDark ? _pal.rowHover : "#F8FAFD"
    readonly property color rowLine: isDark ? _pal.rowLine : "#F0F0F1"
    readonly property color tableHead: isDark ? _pal.tableHead : "#FAFAFB"
    readonly property color trackOff: isDark ? _pal.trackOff : "#D4D4D8"
    readonly property color text: isDark ? _pal.text : "#18181B"
    readonly property color muted: isDark ? _pal.muted : "#5F5F68"
    readonly property color faint: isDark ? _pal.faint : "#666670"
    readonly property color navIdle: isDark ? _pal.navIdle : "#55555E"
    readonly property color deviceIconText: isDark ? _pal.deviceIconText : "#52525B"
    readonly property color line: isDark ? _pal.line : "#E4E4E7"
    readonly property color lineStrong: isDark ? _pal.lineStrong : "#D4D4D8"
    readonly property color brand: isDark ? _pal.brand : "#2563EB"
    readonly property color brandHover: isDark ? _pal.brandHover : "#1D4ED8"
    readonly property color brandSoft: isDark ? _pal.brandSoft : "#EFF5FF"
    readonly property color brandSoftStrong: isDark ? _pal.brandSoftStrong : "#E7EFFD"
    readonly property color brandBorder: isDark ? _pal.brandBorder : "#D8E3F8"
    readonly property color cardHoverBorder: isDark ? _pal.cardHoverBorder : "#C7D7F6"
    readonly property color avatarBg: isDark ? _pal.avatarBg : "#E4EBF7"
    readonly property color avatarText: isDark ? _pal.avatarText : "#315CA8"
    readonly property color success: isDark ? _pal.success : "#15803D"
    readonly property color successSoft: isDark ? _pal.successSoft : "#EFFAF3"
    readonly property color successBorder: isDark ? _pal.successBorder : "#D6EBDE"
    readonly property color warning: isDark ? _pal.warning : "#B45309"
    readonly property color warningSoft: isDark ? _pal.warningSoft : "#FFF7ED"
    readonly property color danger: isDark ? _pal.danger : "#C43235"
    readonly property color dangerSoft: isDark ? _pal.dangerSoft : "#FFF1F1"
    readonly property color dangerBorder: isDark ? _pal.dangerBorder : "#F0C8CA"
    readonly property color heroHalo: isDark ? _pal.heroHalo : "#F8FAFD"
    readonly property color heroRing: isDark ? _pal.heroRing : "#F0F4F9"
    readonly property color heroSignalBg: isDark ? _pal.heroSignalBg : "#F3FAF5"
    readonly property color scoreBar: isDark ? _pal.scoreBar : "#DCEFE3"
    readonly property color chartBarIdle: isDark ? _pal.chartBarIdle : "#C7D9FB"
    readonly property color loginPanelBg: isDark ? _pal.loginPanelBg : "#F4F7FC"
    readonly property color overlay: isDark ? _pal.overlay : "#520F121C"
    readonly property color overlaySoft: isDark ? _pal.overlaySoft : "#470F121C"
    readonly property color switchKnob: isDark ? _pal.switchKnob : "#FFFFFF"
    readonly property color solidFg: isDark ? _pal.solidFg : "#FFFFFF"
    readonly property color solidBtnHover: isDark ? _pal.solidBtnHover : "#303036"
    readonly property color segmentSelected: isDark ? _pal.segmentSelected : "#FFFFFF"
    readonly property color railField: isDark ? _pal.railField : "#B8FFFFFF"
    readonly property color navCounterBg: isDark ? _pal.navCounterBg : "#FFFFFF"
    readonly property color activityLine: isDark ? _pal.activityLine : "#F1F1F2"

    // 派生色 / Derived colors：开关圆点描边，深色下略加深以压住亮轨道。
    readonly property color knobBorder: Qt.rgba(0, 0, 0, isDark ? 0.20 : 0.13)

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
