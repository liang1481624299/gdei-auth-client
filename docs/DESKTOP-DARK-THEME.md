# 桌面端暗色模式配色方案 / Desktop Dark Themes

> 适用范围：`qml/desktop/` 桌面端 UI（1280×800，Qt Quick / Basic 样式）。
> 令牌落点：`qml/desktop/theme/Theme.qml`。本文只定义颜色，字号、圆角、间距、动效沿用现有令牌。
> 覆盖范围：5 套完整暗色方案，共用 47 个语义令牌（现有 37 个 + 新增 10 个）。每套方案都填满全部令牌，组件代码不需要随方案变化。

---

## 0. 先看结论

| 方案 | 气质 | 根背景 / 卡片 | 主色 | 适合 | 注意 |
|---|---|---|---|---|---|
| **A 暖石墨 · 皇家蓝**（推荐） | 温暖、稳重，最接近现有浅色的气质 | `#141413` / `#1C1C1A` | `#4C8DFF` | 默认主题、长时间办公、正式场景 | 最安全，与现有品牌连续 |
| **B 冷岩灰 · 天青蓝** | 冷峻、清晰，偏开发者控制台 | `#0E1116` / `#161B22` | `#38BDF8` | 技术用户、日志/诊断密集 | 天青与成功绿距离略近，状态必须带图标/文案 |
| **C OLED 纯黑 · 电光蓝** | 极简、最高对比、省电 | `#000000` / `#0C0C0E` | `#3B82F6` | OLED 屏、夜间、展示 | 纯黑大面积可能产生拖影/光晕，白字略刺眼 |
| **D 深海蓝 · 冰蓝** | 沉浸、海军蓝、夜间感强 | `#0A1020` / `#111A2E` | `#5B9DFF` | 夜间长时使用、强调品牌氛围 | 饱和度最高，低端屏可能偏色 |
| **E 靛夜 · 紫罗兰** | 个性化、年轻、有记忆点 | `#100E15` / `#191620` | `#8B7CF6` | 个性化主题、活动版 | 紫色与危险红在部分色弱下接近，必须保留图标/文字 |

**默认选 A。** 它延续现有 `#FAFAF9 / #2563EB` 的暖中性 + 皇家蓝关系，视觉迁移成本最低。B 适合作为「技术模式」备选；C 适合作为 OLED/高对比选项；D、E 建议作为可选主题，而不是默认值。

所有方案的正文对比度均 ≥ 4.5:1（详见第 6 节）。

---

## 1. 设计原则

1. **保留各方案的色温。** 浅色端是暖中性；暗色端不是统一反相成蓝灰。A 暖石墨、B 冷岩灰、C 纯黑、D 海军蓝、E 靛紫，五种色温对应五种使用场景。
2. **用亮度分层，而不是靠描边。** 层级顺序固定为：
   `bg（最底） → railBg（侧栏） → surface（卡片 / 顶栏） → surface2（次级面板 / hover） → surface3（三级 / 选中）`。
   每级只提升约 3–5% 亮度，形成「一层纸叠一层纸」的层次。
3. **品牌色提亮，状态色提高明度。** 浅色端的深蓝、深绿、深黄、深红在暗底上会糊成一片。统一向高明度、略降饱和的方向调整，保证正文级对比度 ≥ 4.5:1。
4. **状态色只表达状态。** 蓝=可交互 / 进行中，绿=正常 / 成功，黄=半连通 / 注意，红=故障 / 破坏性操作。暗色下不新增色相，品牌色不挪用为成功/失败。
5. **大面积低对比，小面积高对比。** 页面底与卡片只差 1 级亮度；文字、图标、状态点才承担高对比。1280 宽的桌面窗口不会变成「一堆发光色块」。

---

## 2. 令牌结构（47 个）

五套方案使用同一套语义令牌，业务 QML 只引用 `Theme.*`，不感知方案。

| 分组 | 数量 | 令牌 |
|---|---|---|
| 背景与表面 | 9 | `bg` `railBg` `surface` `surface2` `surface3` `rowHover` `rowLine` `tableHead` `trackOff` |
| 文字 | 5 | `text` `muted` `faint` `navIdle` `deviceIconText` |
| 描边 | 2 | `line` `lineStrong` |
| 品牌 | 8 | `brand` `brandHover` `brandSoft` `brandSoftStrong` `brandBorder` `cardHoverBorder` `avatarBg` `avatarText` |
| 状态 | 8 | `success` `successSoft` `successBorder` `warning` `warningSoft` `danger` `dangerSoft` `dangerBorder` |
| 装饰 / 浮层 | 8 | `heroHalo` `heroRing` `heroSignalBg` `scoreBar` `chartBarIdle` `loginPanelBg` `overlay` `overlaySoft` |
| 控件 | 7 | `switchKnob` `solidFg` `solidBtnHover` `segmentSelected` `railField` `navCounterBg` `activityLine` |

其中新增的 10 个令牌是：`successBorder` `chartBarIdle` `overlaySoft` `switchKnob` `solidFg` `solidBtnHover` `segmentSelected` `railField` `navCounterBg` `activityLine`。它们替代原先复用 `surface` 或写死浅色值的控件位置，避免暗色下语义反转。

---

## 3. 方案 A（推荐）：暖石墨 · 皇家蓝

延续浅色端的暖中性 DNA：`#FAFAF9` 的石灰暖调下沉为 `#141413` 暖石墨，品牌蓝从 `#2563EB` 提亮到 `#4C8DFF`。

### 3.1 中性色阶

| 层级 | 令牌 | 浅色 | 深色 | 说明 |
|---|---|---|---|---|
| 0 | `bg` | `#FAFAF9` | `#141413` | 窗口 / 页面根背景 |
| 1 | `railBg` | `#F5F5F4` | `#171716` | 左侧导航栏（比页面再深半级） |
| 2 | `surface` | `#FFFFFF` | `#1C1C1A` | 卡片、顶栏、状态栏、弹层 |
| 3 | `surface2` | `#F4F4F5` | `#242422` | 次级面板、hover 底、中性徽章 |
| 4 | `surface3` | `#ECECEE` | `#2C2C29` | 三级底、分段控件选中、评分空柱 |

### 3.2 文字与图标

| 令牌 | 浅色 | 深色 | 用途 |
|---|---|---|---|
| `text` | `#18181B` | `#ECECE7` | 正文、值、标题 |
| `muted` | `#5F5F68` | `#A6A69E` | 次要说明、卡片副标题 |
| `faint` | `#666670` | `#8C8C84` | 占位符、元信息、弱图标 |
| `navIdle` | `#55555E` | `#B8B8B0` | 侧栏未选中项 |
| `deviceIconText` | `#52525B` | `#A6A69E` | 设备卡图标默认色 |

### 3.3 描边与分界

| 令牌 | 浅色 | 深色 | 用途 |
|---|---|---|---|
| `line` | `#E4E4E7` | `#2E2E2B` | 卡片 / 顶栏 / 状态栏 1px 描边 |
| `lineStrong` | `#D4D4D8` | `#55554F` | 输入框、下拉框、次级按钮描边 |
| `rowLine` | `#F0F0F1` | `#262624` | 列表行内分隔线 |
| `rowHover` | `#F8FAFD` | `#222220` | 表格行 hover 底 |
| `tableHead` | `#FAFAFB` | `#1F1F1D` | 表头底 |
| `trackOff` | `#D4D4D8` | `#3E3E3A` | 开关关闭轨 |

### 3.4 品牌蓝

| 令牌 | 浅色 | 深色 | 用途 |
|---|---|---|---|
| `brand` | `#2563EB` | `#4C8DFF` | 实心按钮、选中点、图表强调、焦点环 |
| `brandHover` | `#1D4ED8` | `#7DB2FF` | 品牌色文字 / 图标、hover 态 |
| `brandSoft` | `#EFF5FF` | `#1B2B49` | 品牌色浅底（可信设备、日志高亮） |
| `brandSoftStrong` | `#E7EFFD` | `#22375E` | 侧栏选中项底 |
| `brandBorder` | `#D8E3F8` | `#3D5F96` | 侧栏选中项描边 / 计数徽章描边 |
| `cardHoverBorder` | `#C7D7F6` | `#3D5F96` | 可交互卡片 hover 描边 |
| `avatarBg` | `#E4EBF7` | `#24314A` | 头像底 |
| `avatarText` | `#315CA8` | `#B7CDFF` | 头像首字 |

### 3.5 状态色

| 令牌 | 浅色 | 深色 | 用途 |
|---|---|---|---|
| `success` | `#15803D` | `#4ADE80` | 在线、已认证、成功 |
| `successSoft` | `#EFFAF3` | `#17301F` | 成功浅底 / 状态药丸 |
| `successBorder` **新增** | `#D6EBDE` | `#274B33` | 成功横幅描边 |
| `warning` | `#B45309` | `#FBBF24` | 半连通、探测中、会话将过期 |
| `warningSoft` | `#FFF7ED` | `#33270F` | 警告浅底 / 状态药丸 |
| `danger` | `#C43235` | `#FF7B7B` | 断网、错误、破坏性操作 |
| `dangerSoft` | `#FFF1F1` | `#3A1B1E` | 危险浅底 / 日志 ERROR 行 |
| `dangerBorder` | `#F0C8CA` | `#5A2B2E` | 危险按钮 / 危险卡片描边 |

### 3.6 装饰与浮层

| 令牌 | 浅色 | 深色 | 用途 |
|---|---|---|---|
| `heroHalo` | `#F8FAFD` | `#1F1F1D` | 英雄区光晕（预留） |
| `heroRing` | `#F0F4F9` | `#2B2B28` | 英雄区同心圆 |
| `heroSignalBg` | `#F3FAF5` | `#16271C` | 连接状态圆形图标底 |
| `scoreBar` | `#DCEFE3` | `#1D3A29` | 评分柱已填充 |
| `chartBarIdle` **新增** | `#C7D9FB` | `#2B4470` | 诊断柱状图非高亮柱 |
| `loginPanelBg` | `#F4F7FC` | `#161615` | 登录页右侧面板 |
| `overlay` | `#520F121C` | `#A6000000` | 弹窗遮罩（65% 黑） |
| `overlaySoft` **新增** | `#470F121C` | `#99000000` | 命令面板遮罩（60% 黑） |

### 3.7 控件令牌

这些位置目前直接复用 `Theme.surface` 或写死浅色值，暗色下会语义反转，必须独立成语义令牌：

| 令牌 | 浅色 | 深色 | 替代的现写法 | 原因 |
|---|---|---|---|---|
| `switchKnob` | `#FFFFFF` | `#FFFFFF` | `Toggle.qml` 的 `Theme.surface` | 暗色下 `surface` 变深，开关圆点会在轨道上「消失」 |
| `solidFg` | `#FFFFFF` | `#101626` | `Btn.qml` / `AppCheck.qml` / `selectionColor` 的 `Theme.surface` | 实心品牌蓝上的前景色，不应跟随卡片底色 |
| `solidBtnHover` | `#303036` | `#FFFFFF` | `Btn.qml` 写死的 `#303036` | 主按钮（浅色实心）在暗色下 hover 要更亮，不是更暗 |
| `segmentSelected` | `#FFFFFF` | `#2C2C29` | `SegmentedTabs.qml` 的 `Theme.surface` | 暗色下容器是 `surface2`，选中项必须更亮，否则视觉「下沉」 |
| `railField` | `#B8FFFFFF` | `#212120` | `AppSidebar.qml` 写死的 `#B8FFFFFF` | 侧栏校园选择框的玻璃底，暗色下用不透明石墨更稳 |
| `activityLine` | `#F1F1F2` | `#262624` | `ActivityRow.qml` 写死的 `#F1F1F2` | 与 `rowLine` 对齐 |
| `navCounterBg` | `#FFFFFF` | `#242422` | `NavItem.qml` 的 `Theme.surface` | 选中项底为 `#22375E` 时，计数器不应变成深色「洞」 |

### 3.8 方案 A 对比度验证

| 前景 / 背景 | 对比度 | 结果 |
|---|---|---|
| `text #ECECE7` / `surface #1C1C1A` | **14.40:1** | AAA |
| `text #ECECE7` / `bg #141413` | **15.55:1** | AAA |
| `muted #A6A69E` / `surface` | **6.96:1** | AA |
| `faint #8C8C84` / `surface` | **5.04:1** | AA |
| `navIdle #B8B8B0` / `railBg #171716` | **8.99:1** | AAA |
| `brandHover #7DB2FF` / `surface` | **7.87:1** | AAA |
| `brandHover #7DB2FF` / `brandSoft #1B2B49` | **6.51:1** | AA |
| `solidFg #101626` / `brand #4C8DFF` | **5.63:1** | AA |
| `success #4ADE80` / `successSoft #17301F` | **8.15:1** | AAA |
| `warning #FBBF24` / `warningSoft #33270F` | **8.75:1** | AAA |
| `danger #FF7B7B` / `dangerSoft #3A1B1E` | **6.18:1** | AA |
| `avatarText #B7CDFF` / `avatarBg #24314A` | **8.18:1** | AAA |

**非文本元素**：`line #2E2E2B` 与 `surface` 的对比度约 1.25:1，只承担装饰性分界；输入框/下拉框改用 `lineStrong #55554F`（约 2.3:1），并配合底色差与 `brand` 焦点环（5.33:1）识别。若项目要求严格满足 WCAG 1.4.11 的 3:1，可把 `lineStrong` 提到 `#62625C`，但会明显增加暗色界面的噪点，不建议默认启用。

---

## 4. 备选方案 B–E

### 4.1 方案 B：冷岩灰 · 天青蓝

**气质**：冷蓝灰底 + 天青强调，接近 GitHub / Linear 一类的开发者控制台。界面更「锐」，信息密度高时特别清楚。

**适合**：技术用户、日志与诊断页占比高的场景；作为「技术模式」主题。

**注意**：`#38BDF8` 天青与成功绿 `#56D364` 在色相上偏近，状态不能只靠颜色，必须保留图标 + 文案。悬停/选中的浅底比 A 更蓝，页面整体会更冷。

### 4.2 方案 C：OLED 纯黑 · 电光蓝

**气质**：真正的 `#000000` 根背景，卡片只抬到 `#0C0C0E`。对比度最高、最省电，深色模式下边界最干净。

**适合**：OLED 屏幕、夜间、演示/展示场景；作为「高对比」选项。

**注意**：大面积纯黑与亮白文字在部分屏幕上会有拖影/光晕（halation）；不建议把大面积文字做成纯白 `#FFFFFF`，统一用 `#F5F5F7`。层与层之间只差 4–6 点亮度，低端屏可能看不出卡片边界。

### 4.3 方案 D：深海蓝 · 冰蓝

**气质**：海军蓝表面 + 冰蓝强调，比 B 更饱和、更有「夜间驾驶舱」的沉浸感。

**适合**：夜间长时使用、希望品牌感更强的默认候选；也适合作为登录页/展示页的单独主题。

**注意**：这是五套里饱和度最高的一套，低色域屏幕可能偏紫或偏青；不建议再叠加高饱和壁纸或彩色插画。

### 4.4 方案 E：靛夜 · 紫罗兰

**气质**：靛紫底 + 紫罗兰强调，最年轻、最有记忆点，和蓝/绿系方案区分明显。

**适合**：个性化主题、活动版、面向学生的轻量入口。

**注意**：紫色与危险红在部分色弱类型下可能接近；危险态必须同时使用图标、文案和位置差异，不能只换颜色。作为默认主题会削弱「校园网工具」的正式感，建议只作为可选皮肤。

### 4.5 方案 B–E 完整取值表

> A 的取值见第 3 节；下表列 B/C/D/E 的全部 47 个令牌。用途与 A 完全一致。

| 令牌 | B 冷岩灰 | C OLED 纯黑 | D 深海蓝 | E 靛夜 |
|---|---|---|---|---|
| `bg` | `#0E1116` | `#000000` | `#0A1020` | `#100E15` |
| `railBg` | `#11151B` | `#050506` | `#0D1526` | `#14111B` |
| `surface` | `#161B22` | `#0C0C0E` | `#111A2E` | `#191620` |
| `surface2` | `#1D242D` | `#151518` | `#18233A` | `#211D2B` |
| `surface3` | `#252E39` | `#1E1E22` | `#202D47` | `#2A2536` |
| `rowHover` | `#1B222B` | `#121216` | `#162138` | `#1F1B29` |
| `rowLine` | `#222A34` | `#1B1B1F` | `#1C2942` | `#262133` |
| `tableHead` | `#131920` | `#101013` | `#0E1626` | `#16131C` |
| `trackOff` | `#3B4652` | `#3A3A40` | `#394A66` | `#3E384B` |
| `text` | `#E6EDF3` | `#F5F5F7` | `#E8EDF7` | `#EEEAF5` |
| `muted` | `#9BA7B4` | `#A0A0A8` | `#A3B0C7` | `#A9A1B8` |
| `faint` | `#7D8996` | `#808088` | `#7F8DA5` | `#8B8299` |
| `navIdle` | `#B1BCC8` | `#C4C4CC` | `#B7C3D8` | `#C0B8CD` |
| `deviceIconText` | `#9BA7B4` | `#A0A0A8` | `#A3B0C7` | `#A9A1B8` |
| `line` | `#262E38` | `#232327` | `#22304A` | `#2C2738` |
| `lineStrong` | `#46525F` | `#4A4A52` | `#43546F` | `#4C4559` |
| `brand` | `#38BDF8` | `#3B82F6` | `#5B9DFF` | `#8B7CF6` |
| `brandHover` | `#7DD3FC` | `#60A5FA` | `#8FBCFF` | `#B5A6FF` |
| `brandSoft` | `#12304A` | `#10203A` | `#142A4A` | `#2A2048` |
| `brandSoftStrong` | `#163E58` | `#172B4D` | `#1B355C` | `#352A5C` |
| `brandBorder` | `#1E5A7A` | `#2A4A7F` | `#2F5285` | `#4C3B7A` |
| `cardHoverBorder` | `#1E5A7A` | `#2A4A7F` | `#2F5285` | `#4C3B7A` |
| `avatarBg` | `#1C2A3A` | `#16233A` | `#1C2F50` | `#2A2350` |
| `avatarText` | `#A9D6FF` | `#9EC5FF` | `#B7D2FF` | `#C9BFFF` |
| `success` | `#56D364` | `#22C55E` | `#4ADE80` | `#4ADE80` |
| `successSoft` | `#15301F` | `#0C2414` | `#12281D` | `#18301F` |
| `successBorder` | `#1F4A2D` | `#1C432A` | `#234A33` | `#244C33` |
| `warning` | `#E3B341` | `#F59E0B` | `#FBBF24` | `#FBBF24` |
| `warningSoft` | `#332912` | `#2A1F08` | `#2C2410` | `#342810` |
| `danger` | `#FF7B72` | `#FF6B6B` | `#FF7B7B` | `#FF7B7B` |
| `dangerSoft` | `#3A1A1E` | `#2A1012` | `#341A20` | `#35191E` |
| `dangerBorder` | `#5C2A2B` | `#5A2024` | `#5C2B33` | `#5A2B31` |
| `heroHalo` | `#1A222C` | `#101013` | `#162138` | `#1D1926` |
| `heroRing` | `#26303B` | `#24242A` | `#26334D` | `#2B2639` |
| `heroSignalBg` | `#13251B` | `#0B2413` | `#13271E` | `#14281E` |
| `scoreBar` | `#173322` | `#0F2E18` | `#183425` | `#193326` |
| `chartBarIdle` | `#1B3E54` | `#1B3A66` | `#2A4A78` | `#3B3168` |
| `loginPanelBg` | `#0E1116` | `#000000` | `#0A1020` | `#100E15` |
| `overlay` | `#A6000000` | `#B3000000` | `#A6000000` | `#A6000000` |
| `overlaySoft` | `#99000000` | `#A6000000` | `#99000000` | `#99000000` |
| `switchKnob` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |
| `solidFg` | `#07131F` | `#061020` | `#081326` | `#120E20` |
| `solidBtnHover` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |
| `segmentSelected` | `#252E39` | `#1E1E22` | `#202D47` | `#2A2536` |
| `railField` | `#1A2129` | `#111114` | `#172238` | `#1F1B29` |
| `navCounterBg` | `#1D242D` | `#151518` | `#18233A` | `#211D2B` |
| `activityLine` | `#222A34` | `#1B1B1F` | `#1C2942` | `#262133` |

---

## 5. 五套方案对比度

所有方案的关键文字对均 ≥ 4.5:1。

| 方案 | text/surface | muted/surface | faint/surface | brandHover/surface | solidFg/brand | success/soft | warning/soft | danger/soft |
|---|---|---|---|---|---|---|---|---|
| A 暖石墨 | 14.40:1 | 6.96:1 | 5.04:1 | 7.87:1 | 5.63:1 | 8.15:1 | 8.75:1 | 6.18:1 |
| B 冷岩灰 | 14.64:1 | 7.07:1 | 4.85:1 | 10.38:1 | 8.74:1 | 7.39:1 | 7.36:1 | 6.19:1 |
| C OLED 纯黑 | 17.95:1 | 7.53:1 | 4.99:1 | 7.69:1 | 5.18:1 | 7.21:1 | 7.53:1 | 6.41:1 |
| D 深海蓝 | 14.77:1 | 7.92:1 | 5.17:1 | 8.92:1 | 6.82:1 | 8.95:1 | 9.20:1 | 6.37:1 |
| E 靛夜 | 15.06:1 | 7.20:1 | 4.89:1 | 8.38:1 | 5.69:1 | 8.14:1 | 8.63:1 | 6.39:1 |

**非文本对比**：五套方案的 `lineStrong` 与 `surface` 都在 2.0–2.3:1 之间，只承担控件描边；识别依赖底色差 + `brand` 焦点环（≥ 5:1）。开关圆点在 `#FFFFFF` 与亮品牌色（B/D）上约 2.1–2.7:1，需保留 1px 深色描边（现有 `Toggle.qml` 的 `#22000000` 可改为 `#33000000`）来保证边界。

---

## 6. 组件级应用规则

以下规则对五套方案通用；具体色值取当前方案对应令牌。

### 6.1 左侧导航 / Sidebar
- 底 `railBg`，右描边 `line`。
- 未选中项：图标/文字 `navIdle`；hover 底 `navCounterBg`（等于 `surface2`）。
- 选中项：底 `brandSoftStrong`、描边 `brandBorder`、文字/图标 `brandHover`。
- 校园选择框：`railField` + `line` 描边；状态点保持 `success`。
- 隐私说明卡：`surface` 底 + `line` 描边，与卡片层级一致。
- 计数徽章：底 `navCounterBg`、描边 `brandBorder`、文字 `brandHover`。

### 6.2 顶栏 / 状态栏 / Cards
- 顶栏、状态栏、卡片统一 `surface` + `line` 1px。
- 顶栏搜索框默认 `surface`，hover `surface2`，描边 hover 时 `lineStrong`。
- 卡片 hover 描边用 `cardHoverBorder`，不要用亮品牌色，避免整屏卡片一起发光。

### 6.3 按钮 / Buttons
- 默认按钮：`surface` 底、`line` 描边、`text` 文字；hover 底 `surface2`、描边 `lineStrong`。
- 主按钮（`primary`）：`text` 实心底 + `surface` 文字（自动反相）；hover 用 `solidBtnHover`。
- 蓝按钮（`blue`）：`brand` 底 + `solidFg` 文字；hover `brandHover`。暗色下蓝按钮用深色字是刻意选择——白字在亮蓝上对比不足。
- 危险按钮：`surface` 底 + `danger` 文字 + `dangerBorder` 描边；hover 用 `dangerSoft`。禁止整块大红底。
- 所有按钮 `disabled` 整体 `opacity: 0.45`，不单独做灰色换色。

### 6.4 输入 / 下拉 / 分段控件
- 输入框、下拉框：`surface` 底 + `lineStrong` 描边；聚焦时描边 `brand`，并保留焦点环。
- 下拉弹层：`surface` 底 + `line` 描边；高亮项 `brandSoft`。
- 分段控件：容器 `surface2`，选中块用 `segmentSelected`（暗色下必须比容器亮），未选中文字 `muted`。

### 6.5 开关 / 勾选
- 开关轨：开 `brand`、关 `trackOff`；圆点固定 `switchKnob`，不要再引用 `surface`。
- 勾选框：选中底 `brand`、勾 `solidFg`；未选中底 `surface`、描边 `lineStrong`。

### 6.6 状态药丸 / 徽章 / 日志
- `StatusPill` / `Badge`：浅底用对应的 `*Soft`，文字和圆点用对应的状态色。暗色下浅底已经带色相，不要再加高饱和描边。
- 日志级别底：INFO 行透明，WARN 行 `warningSoft`，ERROR 行 `dangerSoft`；级别文字分别 `warning` / `danger`。
- 在线/离线状态不能只靠颜色，继续保留圆点 + 文案/图标。

### 6.7 图表 / 装饰
- 诊断柱状图：非高亮柱 `chartBarIdle`，当前柱 `brand`。
- 评分柱：已填 `scoreBar`，空柱 `surface3`。
- 英雄区同心圆 `heroRing`，信号圆底 `heroSignalBg`，图标 `success`。
- 所有装饰色都必须是低对比的，不参与信息表达。

### 6.8 浮层 / 登录页
- 普通弹窗遮罩 `overlay`，命令面板 `overlaySoft`；弹层本体 `surface` + `line` 描边，圆角不变。
- 登录页：左栏 `surface`，右栏 `bg`，中间分隔线 `line`；错误文字 `danger`；品牌大字可用 `brand`。

---

## 7. 需要清理的硬编码色

实现暗色模式前，先把这些散落在业务 QML 里的固定颜色收进 `Theme.qml`；否则暗色下会出现「白底残留」。

| 文件 | 现值 | 替换为 |
|---|---|---|
| `qml/Main.qml` | `color: "#FAFAF9"` | `Theme.bg`（需 import theme） |
| `components/Btn.qml` | `"#303036"`（primary hover） | `solidBtnHover` |
| `components/Btn.qml` | `Theme.surface`（primary/blue 前景） | `solidFg` |
| `components/NavItem.qml` | `"#EBEBEA"`（hover） | `surface2` |
| `components/NavItem.qml` | `Theme.surface`（计数徽章底） | `navCounterBg` |
| `components/AppSidebar.qml` | `"#B8FFFFFF"`（校园选择框） | `railField` |
| `components/ActivityRow.qml` | `"#F1F1F2"`（行分隔） | `activityLine` |
| `components/Toggle.qml` | `Theme.surface`（圆点） | `switchKnob` |
| `components/Toggle.qml` | `"#22000000"`（圆点描边） | `Theme.knobBorder`（派生色，深色 20% 黑） |
| `components/SegmentedTabs.qml` | `Theme.surface`（选中块） | `segmentSelected` |
| `components/CommandPalette.qml` | `"#470F121C"` | `overlaySoft` |
| `components/AppConfirm.qml` | `"#520F121C"` | `overlay` |
| `screens/DiagnosticsPage.qml` | `"#C7D9FB"`（柱状图空闲柱） | `chartBarIdle` |
| `screens/AccountPage.qml` | `"#D6EBDE"`（成功横幅描边） | `successBorder` |

---

## 8. 实施方式建议

### 8.1 Theme.qml 双态 + 方案选择

`Theme.qml` 已从纯静态浅色令牌改为双态，五套方案以 `_schemes` 数组内联在同一文件（避免额外 JS 依赖，单例加载顺序更稳定）：

```qml
// Theme.qml
readonly property bool hasBackend: typeof app !== "undefined" && app !== null
                                   && app.config !== undefined
property int previewMode: -1        // QML 侧覆盖；-1 时读配置
property int previewScheme: -1      // 方案 0–4（A–E）
property bool forceDark: false      // 独立出图强制暗色

readonly property int mode: previewMode >= 0 ? previewMode
                            : (hasBackend ? app.config.themeMode : 0)
readonly property bool systemDark: hasBackend ? app.config.systemDark() : false
readonly property bool isDark: forceDark || (mode === 2 ? true : mode === 1 ? false : systemDark)
readonly property int darkScheme: previewScheme >= 0 ? previewScheme
                                 : (hasBackend ? app.config.darkScheme : 0)

readonly property var _schemes: [ /* A–E，各 47 个令牌 */ ]
readonly property var _pal: _schemes[Math.max(0, Math.min(4, darkScheme))]

readonly property color bg:      isDark ? _pal.bg      : "#FAFAF9"
readonly property color surface: isDark ? _pal.surface : "#FFFFFF"
// ...其余 45 个令牌同理
```

注意事项：
- 业务 QML 不改写法，只改 `Theme.qml` 取值；10 个页面自动获得暗色。
- 新增令牌先加进 `Theme.qml`，再替换第 7 节的硬编码色，避免把 `isDark` 判断散落到组件里。
- 浅色端保持现有 37 个颜色不变；方案选择只影响暗色。
- 方案持久化：`ConfigStore` 增加 `darkScheme`（0–4）与 `dark_scheme` 键，`AppController::applyDarkScheme` 负责写盘；设置页「暗色配色」用 5 段 `SegmentedTabs`（A 暖石墨 / B 冷岩灰 / C 纯黑 / D 深海蓝 / E 靛夜），仅深色模式显示，选择即生效并保存。
- 日间同样提供 5 套方案：`lightScheme`（0–4）/`light_scheme`，设置页「日间配色」（A 云白 / B 暖砂 / C 冷灰 / D 青瓷 / E 藕粉），仅浅色模式显示；A 云白与旧版浅色取值完全一致，升级后无视觉变化。
- 主题持久化沿用 `theme_mode` 与 `AppController::applyTheme`；设置页三段控件直接绑定 `Theme.mode`。
- 顶栏右侧另有「跟随系统 → 浅色 → 深色」三态图标按钮，与设置页共用 `applyTheme`，图标随当前模式切换（auto / sun / moon）。
- 切换主题/方案时给大面积的 `color` / `border.color` 加 `Behavior on color { ColorAnimation { duration: Theme.dur } }`（现有组件多数已有），避免整窗闪白。
- 独立出图（`qml.exe qml/Main.qml`）没有 `app` 上下文：`Main.qml` 已支持 `--dark`、`--scheme=N`、`--screen=<route>` 三个预览参数，配合 `--grab=` 逐方案截图走查。

### 8.2 落地顺序

1. ~~改 `Theme.qml` 双态 + 清理第 7 节硬编码色~~（已完成）。
2. ~~内联 A–E 五套 47 令牌，确认浅色端无回归~~（已完成）。
3. ~~设置页提供 5 选 1，默认 A，C++ 持久化~~（已完成）。
4. 逐页走查暗色，重点看登录页、日志级别底、诊断柱状图、弹层、开关、分段控件。

---

## 9. 验收清单

- [ ] 10 个页面在暗色下无白底、白块、白描边残留（重点：登录页、弹层、分段控件、开关）。
- [ ] 所有正文文字与背景对比度 ≥ 4.5:1；弱化文字（`faint`）≥ 4.5:1。
- [ ] 状态色只出现在状态语义处；品牌色不表达成功/失败。
- [ ] 卡片、顶栏、状态栏、侧栏的层级关系与浅色端一致，不发生「选中项下沉」。
- [ ] 弹窗遮罩足够压暗背景，前景弹层与背景可区分。
- [ ] 键盘焦点环在暗色下可见（`brand` 描边，对比度 ≥ 3:1）。
- [ ] 五套方案切换后，所有页面无残留上一套的颜色。
- [ ] 切换主题/方案不闪烁、不丢状态、不重启。
- [ ] 方案 C 在 OLED 屏上无可见拖影；方案 B/D 的状态色旁始终有图标/文案。
