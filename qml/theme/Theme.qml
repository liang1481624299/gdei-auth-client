import QtQuick

// 全局设计令牌 / Global design tokens。
// 视觉基线：docs/APPLE-HIG-DESIGN-STANDARD.md（Apple HIG 对标）——
// 分组式（grouped inset）卡片、克制的层级、8pt 网格、44dp 触控目标、语义色固定映射。
// Apple HIG baseline: grouped inset cards, restrained hierarchy, 8pt grid, 44dp hit targets,
// fixed semantic color mapping. Dark is the reference; light is the same hue family.
// 单一事实来源 / single source of truth：业务 QML 禁止写死色值、字号、间距与圆角。
QtObject {
    id: theme

    // 外观模式：0 跟随系统 / 1 浅色 / 2 深色，持久化于配置。
    property int mode: app.config.themeMode

    // 系统配色方案：Windows 由 C++ 直接读注册表深色偏好（Basic 样式下 Qt
    // styleHints/SystemPalette 不可靠）；其他平台回退 Qt 配色提示。
    readonly property bool systemDark: app.config.systemDark()

    // 手动浅色/深色优先；跟随系统时取 systemDark。
    readonly property bool isDark: mode === 2 ? true : mode === 1 ? false : systemDark

    // ====================================================================
    // 背景层级 / Background hierarchy（规范 §5.3）
    // window（根）→ card（分组卡片）→ secondaryBg（行 hover / 次级面板）
    // → field（输入框 / 内嵌区块）→ controlHover / controlPressed（控件态）
    // ====================================================================
    readonly property color window:           isDark ? "#000000" : "#F2F2F7"   // 根背景 / grouped background
    readonly property color bg:               window                          // alias
    readonly property color card:             isDark ? "#1C1C1E" : "#FFFFFF"  // 分组卡片 / grouped cell
    readonly property color surfaceElevated:  card                            // alias
    readonly property color secondaryBg:      isDark ? "#2C2C2E" : "#F2F2F7"  // 次级面板
    readonly property color surfaceMuted:     secondaryBg                     // alias
    readonly property color field:            isDark ? "#2C2C2E" : "#F2F2F7"  // 输入框底 / 内嵌区块
    readonly property color fieldAlt:         isDark ? "#232325" : "#EBEBF0"  // 内嵌区块的次级底
    readonly property color controlHover:     isDark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)
    readonly property color controlPressed:   isDark ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(0, 0, 0, 0.09)
    readonly property color trackOff:         isDark ? "#39393D" : "#E3E3E8"  // 开关关闭轨 / switch off track
    readonly property color separator:        isDark ? "#38383A" : "#C6C6C8"  // 行分隔线（hairline）
    readonly property color border:           isDark ? "#3A3A3C" : "#D6D6DA"  // 1px 描边
    readonly property color overlay:          isDark ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(0.07, 0.09, 0.15, 0.35)
    readonly property color bannerBg:         isDark ? "#1C1C1E" : "#FFFFFF"  // 提示横幅：跟随卡片底
    readonly property color gridLine:         isDark ? "#2C2C2E" : "#E5E5EA"  // 图表网格线
    readonly property color captchaSurface:   "#FFFFFF"                       // 验证码图片底板

    // ====================================================================
    // 主色与状态色 / Brand & status（规范 §5.1 语义固定映射）
    // ====================================================================
    readonly property color primary:          isDark ? "#0A84FF" : "#0A6ED1"  // 主色（系统蓝，天蓝家族）
    readonly property color primaryForeground: "#FFFFFF"                      // 主按钮 / 实心主色上的文字
    readonly property color onSolid:          "#FFFFFF"                       // 实心状态色上的白字、开关圆点
    readonly property color primaryHover:     isDark ? "#2F96FF" : "#0059B3"
    readonly property color primaryPressed:   isDark ? "#0070E0" : "#004B99"
    readonly property color success:          isDark ? "#30D158" : "#15803D"  // 在线 / 已认证 / 成功
    readonly property color warning:          isDark ? "#FF9F0A" : "#B45309"  // 探测中 / 半连通 / 会话过期
    readonly property color danger:           isDark ? "#FF453A" : "#D70015"  // 断网 / 错误 / 破坏性操作
    readonly property color info:             primary
    readonly property color disabled:         isDark ? "#636366" : "#AEAEB2"

    // 向后兼容别名 / backward-compatible aliases（旧组件引用）
    readonly property color blue:     info
    readonly property color green:    success
    readonly property color orange:   warning
    readonly property color red:      danger
    readonly property color purple:   isDark ? "#BF5AF2" : "#8944AB"
    readonly property color indigo:   isDark ? "#5E5CE6" : "#3634A3"
    readonly property color gray:     isDark ? "#98989F" : "#6E6E73"

    readonly property color focusRing: Qt.rgba(primary.r, primary.g, primary.b, isDark ? 0.55 : 0.40)

    // 状态色低透明填充 / status fills (low alpha)
    function fill(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    readonly property color primaryFill: fill(primary, isDark ? 0.18 : 0.10)
    readonly property color infoFill:    primaryFill
    readonly property color successFill: fill(success, isDark ? 0.18 : 0.10)
    readonly property color greenFill:   successFill
    readonly property color warningFill: fill(warning, isDark ? 0.18 : 0.10)
    readonly property color orangeFill:  warningFill
    readonly property color dangerFill:  fill(danger, isDark ? 0.18 : 0.10)
    readonly property color redFill:     dangerFill
    readonly property color grayFill:    fill(gray, isDark ? 0.16 : 0.08)

    // ====================================================================
    // 文字层级 / Text hierarchy（规范 §5.2）
    // ====================================================================
    readonly property color textPrimary:    isDark ? "#FFFFFF" : "#000000"  // 一级标题 / 核心数字
    readonly property color text:           isDark ? "#EBEBF0" : "#1C1C1E"  // 正文
    readonly property color secondaryLabel: isDark ? "#A1A1A6" : "#6E6E73"  // 次要说明（过 AA）
    readonly property color muted:          secondaryLabel                   // alias
    readonly property color tertiaryLabel:  isDark ? "#8E8E93" : "#6E6E73"  // 占位 / 元信息（过 AA）
    readonly property color quaternaryLabel:isDark ? "#5A5A5F" : "#AEAEB2"
    readonly property color disabledText:   isDark ? "#8E8E93" : "#8E8E93"
    readonly property color disabledBackground: isDark ? "#2C2C2E" : "#E5E5EA"

    // ====================================================================
    // DPI / 字号缩放 / DPI & font scaling（不写死 px）
    // ====================================================================
    readonly property real baseFontPixelSize: 13
    readonly property real systemFontPixelSize: (Qt.application && Qt.application.font
                                                 && Qt.application.font.pixelSize > 0)
                                               ? Qt.application.font.pixelSize
                                               : baseFontPixelSize
    readonly property real fontScale: Math.max(0.9, Math.min(1.75,
                                                   systemFontPixelSize / baseFontPixelSize))
    readonly property real screenScale: {
        var w = Screen.desktopAvailableWidth
        return w > 0 ? Math.max(1.0, Math.min(1.35, w / 1600)) : 1.0
    }
    property real userScale: 1.0
    readonly property real uiScale: Math.max(0.8, Math.min(2.2,
                                               fontScale * userScale * screenScale))

    // 设计像素 -> 当前缩放下的逻辑像素。
    function dp(value) { return Math.round(value * uiScale) }
    readonly property int wheelStep: dp(96)
    readonly property int wheelStepSmall: dp(48)

    // 字体回退链 / font fallback chain：Segoe UI 承载拉丁，CJK 家族依次兜底。
    readonly property string fontFamily: "Segoe UI, " +
        "Noto Sans SC, Noto Sans TC, Noto Sans JP, " +
        "Microsoft YaHei, PingFang SC, PingFang TC, sans-serif"
    readonly property string monoFontFamily: "Cascadia Mono, Consolas, SF Mono, Menlo, monospace"

    // HIG 文本样式阶梯 / HIG text styles（§6.1）
    readonly property int fontCaption:  dp(11)
    readonly property int fontFootnote: dp(12)
    readonly property int fontSubhead:  dp(13)
    readonly property int fontBody:     dp(14)
    readonly property int fontCallout:  dp(15)
    readonly property int fontHeadline: dp(16)
    readonly property int fontTitle3:   dp(19)
    readonly property int fontTitle2:   dp(22)
    readonly property int fontTitle1:   dp(28)
    readonly property int fontLarge:    dp(34)   // 大标题 / Large Title
    readonly property int fontDisplay:  dp(40)   // KPI 大数字

    readonly property real lineHeightTight: 1.15   // 大标题
    readonly property real lineHeightBody:  1.35   // 多行正文
    readonly property real lineHeightList:  1.20   // 列表行内两行

    readonly property int weightRegular:  400
    readonly property int weightMedium:   500
    readonly property int weightSemibold: 600
    readonly property int weightBold:     700

    // ====================================================================
    // 圆角 / Radius（规范 §7：靠色阶与边框分层，不靠大圆角）
    // ====================================================================
    readonly property int radiusBadge:   dp(6)   // 徽章角标
    readonly property int radiusControl: dp(10)  // 按钮 / 输入框 / 下拉 / 图标方块
    readonly property int radiusSmall:   dp(8)   // 小图标方块 / 内嵌块
    readonly property int radiusCard:    dp(12)  // 分组卡片
    readonly property int radius:        dp(12)  // alias
    readonly property int radiusLarge:   dp(16)  // 弹窗 / 大容器
    readonly property int radiusPill:    999

    // ====================================================================
    // 间距 / Spacing（8pt 基准网格，规范 §4.2）
    // ====================================================================
    readonly property int sp1:  dp(2)    // 极紧间距（图标与文字）
    readonly property int sp2:  dp(4)    // 标签 / 小字组件
    readonly property int sp3:  dp(6)    // 紧凑控件内间距
    readonly property int sp4:  dp(8)    // 控件垂直间距
    readonly property int sp5:  dp(10)
    readonly property int sp6:  dp(12)
    readonly property int sp8:  dp(16)   // 卡片之间
    readonly property int sp10: dp(20)   // 卡片内边距 / 分组之间
    readonly property int sp12: dp(24)   // 页面外边距
    readonly property int sp16: dp(32)

    readonly property int pageMargin:     sp12
    readonly property int pageSideMargin: sp10   // 页面左右留白
    readonly property int cardPadding:    sp8    // 卡片内边距（分组卡内由行承担）
    readonly property int cardSpacing:    sp8    // 同组卡片之间
    readonly property int groupSpacing:   sp10   // 不同分组之间
    readonly property int controlGap:     sp4

    // ====================================================================
    // 尺寸 / Sizing（HIG：触控目标 ≥44，行高 52）
    // ====================================================================
    readonly property int touchTarget:    dp(44)
    readonly property int inputHeight:    dp(44)   // 输入框高度
    readonly property int buttonHeight:   dp(44)   // 按钮高度
    readonly property int rowHeight:      dp(52)   // 列表行最小高度
    readonly property int rowPaddingH:    dp(16)   // 行左右内边距
    readonly property int iconTile:       dp(30)   // 行首图标方块
    readonly property int iconTileRadius: dp(7)
    readonly property int navBarHeight:   dp(58)   // 底部导航高度
    readonly property int headerTopGap:   sp6      // 标题区上留白
    readonly property int headerBottomGap:sp8      // 标题区下留白
    readonly property int separatorInset: dp(16)   // 分隔线左侧缩进（始终从内容起点开始）
    readonly property int maxContentWidth: dp(1080)
    readonly property int contentMaxWidth: dp(1080)
    readonly property int compactBreakpoint: dp(600)
    readonly property int wideBreakpoint: dp(960)
    readonly property int narrowBreakpoint: dp(320)

    // ====================================================================
    // 设备分级与默认窗口比例 / Device class & default window aspect
    // ====================================================================
    readonly property string platformOs: Qt.platform.os
    readonly property bool mobilePlatform: platformOs === "android" || platformOs === "ios"
    readonly property bool tablet: mobilePlatform &&
        Math.min(Screen.desktopAvailableWidth, Screen.desktopAvailableHeight) >= 600
    readonly property bool phone: mobilePlatform && !tablet
    readonly property bool desktopDevice: !mobilePlatform
    readonly property bool screenPortrait: Screen.desktopAvailableHeight >= Screen.desktopAvailableWidth

    readonly property real defaultRatioW: desktopDevice ? 9
        : phone ? 9
        : tablet ? (screenPortrait ? 3 : 4)
        : 9
    readonly property real defaultRatioH: desktopDevice ? 16
        : phone ? 21
        : tablet ? (screenPortrait ? 4 : 3)
        : 16

    // ====================================================================
    // 阴影 / Shadow（HIG：极轻，靠色阶分层）
    // ====================================================================
    readonly property color shadowColor: "#000000"
    readonly property real shadowOpacityCard: isDark ? 0.20 : 0.06
    readonly property real shadowOpacityCtrl: isDark ? 0.14 : 0.04
    readonly property real shadowElevCard: 0.5
    readonly property real disabledOpacity: 0.40

    // ====================================================================
    // 动效 / Motion（规范 §9.6：短、克制、可预期）
    // ====================================================================
    readonly property int duration:        200
    readonly property int durationFast:    150
    readonly property int durationNormal:  200
    readonly property int durationSlow:    240
    readonly property int durationEntrance: 200

    function pressed(c) { return Qt.darker(c, isDark ? 1.15 : 1.08) }
    function hovered(c) { return Qt.lighter(c, isDark ? 1.08 : 1.03) }
}
