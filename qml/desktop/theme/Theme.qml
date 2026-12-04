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
    property int previewLightScheme: -1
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
    // 日间配色：0=A 云白 / 1=B 暖砂 / 2=C 冷灰 / 3=D 青瓷 / 4=E 藕粉。
    // Light palette: 0=cloud white, 1=warm sand, 2=cool gray, 3=celadon, 4=lotus.
    readonly property int lightScheme: previewLightScheme >= 0
                                       ? previewLightScheme
                                       : (hasBackend && app.config.lightScheme !== undefined
                                          ? app.config.lightScheme : 0)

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

    // 日间四套方案与深色方案共用同一组语义令牌，业务 QML 无需感知方案差异。
    // Four light palettes share the same semantic token set as the dark ones.
    readonly property var _lightSchemes: [
        // A 云白 · 皇家蓝（现有浅色，保持像素级不变）
        {
            bg: "#FAFAF9", railBg: "#F5F5F4", surface: "#FFFFFF", surface2: "#F4F4F5", surface3: "#ECECEE",
            rowHover: "#F8FAFD", rowLine: "#F0F0F1", tableHead: "#FAFAFB", trackOff: "#D4D4D8",
            text: "#18181B", muted: "#5F5F68", faint: "#666670", navIdle: "#55555E", deviceIconText: "#52525B",
            line: "#E4E4E7", lineStrong: "#D4D4D8", brand: "#2563EB", brandHover: "#1D4ED8",
            brandSoft: "#EFF5FF", brandSoftStrong: "#E7EFFD", brandBorder: "#D8E3F8", cardHoverBorder: "#C7D7F6",
            avatarBg: "#E4EBF7", avatarText: "#315CA8", success: "#15803D", successSoft: "#EFFAF3",
            successBorder: "#D6EBDE", warning: "#B45309", warningSoft: "#FFF7ED", danger: "#C43235",
            dangerSoft: "#FFF1F1", dangerBorder: "#F0C8CA", heroHalo: "#F8FAFD", heroRing: "#F0F4F9",
            heroSignalBg: "#F3FAF5", scoreBar: "#DCEFE3", chartBarIdle: "#C7D9FB", loginPanelBg: "#F4F7FC",
            overlay: "#520F121C", overlaySoft: "#470F121C", switchKnob: "#FFFFFF", solidFg: "#FFFFFF",
            solidBtnHover: "#303036", segmentSelected: "#FFFFFF", railField: "#B8FFFFFF",
            navCounterBg: "#FFFFFF", activityLine: "#F1F1F2"
        },
        // B 暖砂 · 陶土橙
        {
            bg: "#FAF6EF", railBg: "#F5EFE4", surface: "#FFFDF8", surface2: "#F6F0E5", surface3: "#EDE5D6",
            rowHover: "#FBF6EB", rowLine: "#F1E9DB", tableHead: "#FBF7EF", trackOff: "#D8CEBC",
            text: "#221C14", muted: "#63594B", faint: "#6D6355", navIdle: "#5A5145", deviceIconText: "#5A5145",
            line: "#E8DFCF", lineStrong: "#D6C9B3", brand: "#A1521C", brandHover: "#854112",
            brandSoft: "#FBF1E4", brandSoftStrong: "#F6E6D2", brandBorder: "#EBD6BA", cardHoverBorder: "#DCC3A2",
            avatarBg: "#F1E4CF", avatarText: "#8A4B16", success: "#15803D", successSoft: "#EFFAF3",
            successBorder: "#D6EBDE", warning: "#B45309", warningSoft: "#FFF7ED", danger: "#C43235",
            dangerSoft: "#FFF1F1", dangerBorder: "#F0C8CA", heroHalo: "#FBF5EA", heroRing: "#F5EBDC",
            heroSignalBg: "#F2F8F1", scoreBar: "#DCE9D9", chartBarIdle: "#E7D3B4", loginPanelBg: "#F7EFE2",
            overlay: "#520F121C", overlaySoft: "#470F121C", switchKnob: "#FFFFFF", solidFg: "#FFFFFF",
            solidBtnHover: "#3A2E20", segmentSelected: "#FFFFFF", railField: "#C4FFFFFF",
            navCounterBg: "#FFFFFF", activityLine: "#F2EADC"
        },
        // C 冷灰 · 松石绿
        {
            bg: "#F7F8FA", railBg: "#F1F3F6", surface: "#FFFFFF", surface2: "#F2F4F7", surface3: "#E8EBF0",
            rowHover: "#F7F9FB", rowLine: "#EDF0F3", tableHead: "#F8FAFC", trackOff: "#CCD2DA",
            text: "#14171C", muted: "#59616C", faint: "#646C77", navIdle: "#545C66", deviceIconText: "#525A64",
            line: "#E0E4EA", lineStrong: "#CBD2DB", brand: "#0F766E", brandHover: "#115E59",
            brandSoft: "#E8F5F2", brandSoftStrong: "#D8EDE8", brandBorder: "#BFE0D9", cardHoverBorder: "#A5D0C7",
            avatarBg: "#DEEBE8", avatarText: "#0B4F4A", success: "#15803D", successSoft: "#EFFAF3",
            successBorder: "#D6EBDE", warning: "#B45309", warningSoft: "#FFF7ED", danger: "#C43235",
            dangerSoft: "#FFF1F1", dangerBorder: "#F0C8CA", heroHalo: "#F6F9FA", heroRing: "#EDF2F4",
            heroSignalBg: "#F3FAF5", scoreBar: "#D8EAE4", chartBarIdle: "#BCD7D2", loginPanelBg: "#F2F6F7",
            overlay: "#520F121C", overlaySoft: "#470F121C", switchKnob: "#FFFFFF", solidFg: "#FFFFFF",
            solidBtnHover: "#26302F", segmentSelected: "#FFFFFF", railField: "#B8FFFFFF",
            navCounterBg: "#FFFFFF", activityLine: "#EEF1F3"
        },
        // D 青瓷 · 湖蓝
        {
            bg: "#F5FAFA", railBg: "#EDF5F4", surface: "#FFFFFF", surface2: "#F0F6F5", surface3: "#E2EFEC",
            rowHover: "#F5FBF9", rowLine: "#EAF3F1", tableHead: "#F7FBFA", trackOff: "#C9DAD7",
            text: "#12201E", muted: "#50635F", faint: "#5B6E6A", navIdle: "#4C5E5B", deviceIconText: "#4A5C58",
            line: "#DCEAE6", lineStrong: "#C4D9D4", brand: "#0E7490", brandHover: "#155E75",
            brandSoft: "#E9F6FA", brandSoftStrong: "#D8EEF5", brandBorder: "#BEE1EC", cardHoverBorder: "#A2D2E0",
            avatarBg: "#DCEFEB", avatarText: "#0C5560", success: "#15803D", successSoft: "#EFFAF3",
            successBorder: "#D6EBDE", warning: "#B45309", warningSoft: "#FFF7ED", danger: "#C43235",
            dangerSoft: "#FFF1F1", dangerBorder: "#F0C8CA", heroHalo: "#F4FAFA", heroRing: "#EAF4F3",
            heroSignalBg: "#F1FAF5", scoreBar: "#D7EDE3", chartBarIdle: "#BBDFE7", loginPanelBg: "#F1F8F8",
            overlay: "#520F121C", overlaySoft: "#470F121C", switchKnob: "#FFFFFF", solidFg: "#FFFFFF",
            solidBtnHover: "#1E3236", segmentSelected: "#FFFFFF", railField: "#B8FFFFFF",
            navCounterBg: "#FFFFFF", activityLine: "#EDF4F3"
        },
        // E 藕粉 · 玫紫
        {
            bg: "#FBF7F8", railBg: "#F7F0F2", surface: "#FFFDFD", surface2: "#F8F1F3", surface3: "#F0E5E8",
            rowHover: "#FBF6F7", rowLine: "#F4EAED", tableHead: "#FBF8F9", trackOff: "#DCCCD1",
            text: "#201619", muted: "#63555A", faint: "#6D5F64", navIdle: "#5A4C51", deviceIconText: "#5A4C51",
            line: "#ECE0E3", lineStrong: "#DCC9CE", brand: "#A63D5C", brandHover: "#8C304C",
            brandSoft: "#FBEFF2", brandSoftStrong: "#F7E1E7", brandBorder: "#EDCFD7", cardHoverBorder: "#DFB7C2",
            avatarBg: "#F2E1E6", avatarText: "#8A344D", success: "#15803D", successSoft: "#EFFAF3",
            successBorder: "#D6EBDE", warning: "#B45309", warningSoft: "#FFF7ED", danger: "#C43235",
            dangerSoft: "#FFF1F1", dangerBorder: "#F0C8CA", heroHalo: "#FBF6F7", heroRing: "#F5EDEF",
            heroSignalBg: "#F5FAF5", scoreBar: "#DFEAE0", chartBarIdle: "#E4CAD3", loginPanelBg: "#F8F1F3",
            overlay: "#520F121C", overlaySoft: "#470F121C", switchKnob: "#FFFFFF", solidFg: "#FFFFFF",
            solidBtnHover: "#32252A", segmentSelected: "#FFFFFF", railField: "#C4FFFFFF",
            navCounterBg: "#FFFFFF", activityLine: "#F4EDEF"
        }
    ]
    readonly property var _lightPal: _lightSchemes[Math.max(0, Math.min(4, lightScheme))]

    // ---- 颜色 / Colors ----
    readonly property color bg: isDark ? _pal.bg : _lightPal.bg
    readonly property color railBg: isDark ? _pal.railBg : _lightPal.railBg
    readonly property color surface: isDark ? _pal.surface : _lightPal.surface
    readonly property color surface2: isDark ? _pal.surface2 : _lightPal.surface2
    readonly property color surface3: isDark ? _pal.surface3 : _lightPal.surface3
    readonly property color rowHover: isDark ? _pal.rowHover : _lightPal.rowHover
    readonly property color rowLine: isDark ? _pal.rowLine : _lightPal.rowLine
    readonly property color tableHead: isDark ? _pal.tableHead : _lightPal.tableHead
    readonly property color trackOff: isDark ? _pal.trackOff : _lightPal.trackOff
    readonly property color text: isDark ? _pal.text : _lightPal.text
    readonly property color muted: isDark ? _pal.muted : _lightPal.muted
    readonly property color faint: isDark ? _pal.faint : _lightPal.faint
    readonly property color navIdle: isDark ? _pal.navIdle : _lightPal.navIdle
    readonly property color deviceIconText: isDark ? _pal.deviceIconText : _lightPal.deviceIconText
    readonly property color line: isDark ? _pal.line : _lightPal.line
    readonly property color lineStrong: isDark ? _pal.lineStrong : _lightPal.lineStrong
    readonly property color brand: isDark ? _pal.brand : _lightPal.brand
    readonly property color brandHover: isDark ? _pal.brandHover : _lightPal.brandHover
    readonly property color brandSoft: isDark ? _pal.brandSoft : _lightPal.brandSoft
    readonly property color brandSoftStrong: isDark ? _pal.brandSoftStrong : _lightPal.brandSoftStrong
    readonly property color brandBorder: isDark ? _pal.brandBorder : _lightPal.brandBorder
    readonly property color cardHoverBorder: isDark ? _pal.cardHoverBorder : _lightPal.cardHoverBorder
    readonly property color avatarBg: isDark ? _pal.avatarBg : _lightPal.avatarBg
    readonly property color avatarText: isDark ? _pal.avatarText : _lightPal.avatarText
    readonly property color success: isDark ? _pal.success : _lightPal.success
    readonly property color successSoft: isDark ? _pal.successSoft : _lightPal.successSoft
    readonly property color successBorder: isDark ? _pal.successBorder : _lightPal.successBorder
    readonly property color warning: isDark ? _pal.warning : _lightPal.warning
    readonly property color warningSoft: isDark ? _pal.warningSoft : _lightPal.warningSoft
    readonly property color danger: isDark ? _pal.danger : _lightPal.danger
    readonly property color dangerSoft: isDark ? _pal.dangerSoft : _lightPal.dangerSoft
    readonly property color dangerBorder: isDark ? _pal.dangerBorder : _lightPal.dangerBorder
    readonly property color heroHalo: isDark ? _pal.heroHalo : _lightPal.heroHalo
    readonly property color heroRing: isDark ? _pal.heroRing : _lightPal.heroRing
    readonly property color heroSignalBg: isDark ? _pal.heroSignalBg : _lightPal.heroSignalBg
    readonly property color scoreBar: isDark ? _pal.scoreBar : _lightPal.scoreBar
    readonly property color chartBarIdle: isDark ? _pal.chartBarIdle : _lightPal.chartBarIdle
    readonly property color loginPanelBg: isDark ? _pal.loginPanelBg : _lightPal.loginPanelBg
    readonly property color overlay: isDark ? _pal.overlay : _lightPal.overlay
    readonly property color overlaySoft: isDark ? _pal.overlaySoft : _lightPal.overlaySoft
    readonly property color switchKnob: isDark ? _pal.switchKnob : _lightPal.switchKnob
    readonly property color solidFg: isDark ? _pal.solidFg : _lightPal.solidFg
    readonly property color solidBtnHover: isDark ? _pal.solidBtnHover : _lightPal.solidBtnHover
    readonly property color segmentSelected: isDark ? _pal.segmentSelected : _lightPal.segmentSelected
    readonly property color railField: isDark ? _pal.railField : _lightPal.railField
    readonly property color navCounterBg: isDark ? _pal.navCounterBg : _lightPal.navCounterBg
    readonly property color activityLine: isDark ? _pal.activityLine : _lightPal.activityLine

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
