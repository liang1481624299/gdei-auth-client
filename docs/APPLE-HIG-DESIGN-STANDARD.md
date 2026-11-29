# Apple HIG 视觉与交互开发规范（gdei-connect 强制对标版）

> 适用项目：gdei-connect 校园内网 P2P 协作客户端（Qt6 + C++20 + QML，跨 Windows / macOS / Linux / Android）
> 强制效力：本文档是本项目 **视觉样式与交互行为** 的开发基线。新增页面、组件、文案、动效与状态展示，必须先对照本文档；与既有 `docs/UI-DESIGN-SPEC.md` 冲突时，交互状态隔离以 `UI-DESIGN-SPEC.md` 为准，视觉令牌与组件行为以本文档为准。
> 来源：Apple Human Interface Guidelines（下文简称 HIG），章节链接见 §2。本文不照搬 Apple 系统 API（SwiftUI / UIKit / AppKit），而是把 HIG 的原则与阈值翻译为本项目 QML 可执行的规则，落地到 `qml/theme/Theme.qml` 令牌与 `qml/components/` 组件。

## 1. 定位与边界

- 本项目是跨平台桌面 + 移动应用，不是 Apple 原生 App；**不要求复刻 Liquid Glass 材质、SF 字体或 macOS/iOS 控件外观**，但必须继承 HIG 的设计判断：清晰层级、一致反馈、用户可控、容错可恢复、无障碍可读。
- 项目视觉基底为「现代暗色 SaaS 控制台」，深色为规范基准，浅色由同色相家族派生；HIG 的浅色/深色/高对比度三态适配要求同样适用。
- 所有视觉取值必须走 `Theme.qml` 令牌（颜色、字号、间距、圆角、尺寸、动效时长），**禁止在业务 QML 里写死 px、色值或魔法数字**。

## 2. 来源章节（HIG 原文）

| 主题 | HIG 章节 | 链接 |
|---|---|---|
| 设计原则 | Design principles | https://developer.apple.com/cn/design/human-interface-guidelines/design-principles |
| 布局 | Layout | https://developer.apple.com/cn/design/human-interface-guidelines/layout |
| 颜色 | Color | https://developer.apple.com/cn/design/human-interface-guidelines/color |
| 字体排印 | Typography | https://developer.apple.com/cn/design/human-interface-guidelines/typography |
| 材质 | Materials | https://developer.apple.com/cn/design/human-interface-guidelines/materials |
| 无障碍 | Accessibility | https://developer.apple.com/cn/design/human-interface-guidelines/accessibility |
| 按钮 | Buttons | https://developer.apple.com/cn/design/human-interface-guidelines/buttons |
| 提醒 | Alerts | https://developer.apple.com/cn/design/human-interface-guidelines/alerts |

> 未单独拉取的章节（导航、列表、表单、开关、进度反馈等）按上述原则与既有组件惯例执行；HIG 与本文档均未覆盖的细节，优先沿用仓库内既有同类页面的做法，保持全应用一致。

## 3. 设计原则（HIG 八原则 → 项目强制规则）

| HIG 原则 | 原意 | 项目强制规则 |
|---|---|---|
| 目标感 Purpose | 设计始于意图，聚焦最重要的功能 | 每个页面只服务一个主任务；主操作触手可及，次要/规划中能力收进次级入口，不与主任务争视觉权重 |
| 能动性 Agency | 让用户自由操作、了解现状、可从误操作恢复 | 所有可执行操作给出明确当前状态；破坏性操作可撤销或有确认出口；不把用户锁死在单一流程里，引导流程可跳过/退出 |
| 责任感 Responsibility | 用途透明、优先安全与隐私 | 收集账号口令、设备信息、网络探测时在 UI 明示用途；口令走平台安全存储，不在界面/日志/提交里明文回显；风险能力（P2P、共享、探测）显性告知 |
| 熟悉感 Familiarity | 复用用户已知概念，外观与交互一致 | 同类信息用同类卡片/行/图标；同一动作在全应用用同一组件、同一位置、同一文案；不发明用户没见过的控件隐喻 |
| 灵活 Flexibility | 适配不同情境、输入方式与平台 | 同时支持键盘、指针、触控；布局随窗口宽度在窄/中/宽断点重排；跨平台行为一致，不因平台砍掉核心交互 |
| 简洁 Simplicity | 仅含必要内容，建立层级 | 去除装饰性冗余；标签用词精简；靠字号/字重/颜色/位置建立层级，而不是堆边框和色块 |
| 匠心 Craft | 细节质量奠定基调：对齐、流畅动画、精准措辞 | 控件对齐网格、间距一致、动画流畅不卡顿；文案经校对；发布后持续对齐平台与设计模式更新 |
| 愉悦感 Delight | 情绪与整体体验，但不喧宾夺主 | 状态动画与空态/骨架可以提升体验，但不能妨碍完成任务；愉悦感服务于任务，不做无意义装饰 |

## 4. 布局与网格

### 4.1 安全区与边距

- 内容不得贴屏幕边缘；页面左右留白走 `th.pageSideMargin`（`sp10`），页面外边距走 `th.pageMargin`（`sp12`），卡片内边距走 `th.cardPadding`（`sp10`）。
- 顶部标题区、底部导航/操作区不得遮挡主内容；滚动内容与固定操作条之间保留 `th.cardSpacing`（`sp8`）以上间距。
- 宽屏内容居中限宽：`th.contentMaxWidth`（1080 dp），超出后两侧留白，不拉满整屏导致行长过长。

### 4.2 间距网格（8px 基准）

- 间距只能取 Theme 间距令牌：`sp1=2 / sp2=4 / sp3=6 / sp4=8 / sp5=10 / sp6=12 / sp8=16 / sp10=20 / sp12=24 / sp16=32`。
- 卡片之间用 `sp8`，卡片内控件垂直间距用 `sp4`，图标与文字用 `sp1`/`sp2`；禁止在组件间出现无令牌依据的零散 px 间距。
- 同组行/列间距必须一致；网格中部分露出的离屏内容，左右露出宽度应对称。

### 4.3 响应式断点

- 断点令牌：`th.narrowBreakpoint=320`、`th.compactBreakpoint=600`、`th.wideBreakpoint=960`。
- 窄屏：多列字段降为单列，按钮纵向堆叠；宽屏：信息卡片可双列/多列，但列间距与行高保持一致。
- 窗口缩放、旋转、字体放大时，相对层级不能塌掉；重要内容优先保留，次要说明可折行或让位。

## 5. 颜色与状态语义

### 5.1 语义色固定映射（禁止换色指代不同含义）

| 语义 | 令牌 | 用途 | 禁止事项 |
|---|---|---|---|
| 主色/可交互 | `th.primary`（天蓝 sky） | 主按钮、可点链接、聚焦环、选中态 | 不用主色渲染不可交互文本或禁用态 |
| 成功/在线 | `th.success` | 在线、已认证、操作成功 | 不用于警告或危险 |
| 警告/半连通 | `th.warning` | 探测中、会话过期、半连通 | 不替代错误红 |
| 危险/错误 | `th.danger` | 断网、错误、不可逆破坏操作 | 不用于普通次要操作 |
| 禁用 | `th.disabled` / `th.disabledText` | 不可用控件与占位 | 禁用态不得仍呈现可点击主色 |

- 状态填充一律走低透明令牌：`th.successFill / warningFill / dangerFill / primaryFill`，不在业务代码里手写 `Qt.rgba(...)` 调色。
- **颜色不能是唯一信息载体**：在线/离线、成功/失败必须同时有图标或文字说明（色盲用户可辨）。

### 5.2 对比度与深浅色

- 文本/图标与背景必须满足 WCAG AA：常规文字（≤17pt）对比度 ≥ 4.5:1；18pt 及以上或粗体 ≥ 3:1。
- 浅色、深色、增强对比度三种环境下都要复核可读性；`th.textPrimary / text / secondaryLabel / tertiaryLabel` 已按双态校准，新增文本优先复用既有文字层级，不自造灰阶。
- 状态色在深色态提亮、浅色态加深以过对比（见 `th.primary` 双态取值）；自定义颜色必须同时给浅色/深色变体。
- 品牌主色为天蓝；紫/冰蓝/青仅作低剂量点缀，不抢占状态色语义。

### 5.3 背景层级

- 层级自上而下：`window`（根背景）→ `card`（卡片面板）→ `secondaryBg`（次级面板/hover）→ `field`（输入框/分隔填充）→ `controlHover/controlPressed`（控件态）。
- 分隔用 `th.separator` 或 1px `th.border`；浮层遮罩用 `th.overlay`。

## 6. 字体排印

### 6.1 字号层级（对应 HIG 文本样式）

| HIG 样式 | 项目字号令牌 | 字重 | 典型用途 |
|---|---|---|---|
| 大标题 / Large Title | `th.fontLarge` (34) | `weightBold` | 页面主标题、KPI 大数字可再用 `fontDisplay` (40) |
| 标题 1 / Title 1 | `th.fontTitle1` (28) | `weightBold` | 一级区块标题 |
| 标题 2 / Title 2 | `th.fontTitle2` (22) | `weightBold` | 卡片组标题 |
| 标题 3 / Title 3 | `th.fontTitle3` (19) | `weightMedium/Semibold` | 卡片内小标题 |
| 正文 / Body | `th.fontBody` (14) | `weightRegular` | 主要信息、表单 |
| 标注 / Callout | `th.fontCallout` (15) | `weightMedium` | 强调正文 |
| 副标题 / Subhead | `th.fontSubhead` (13) | `weightMedium` | 行内次级信息 |
| 脚注 / Footnote | `th.fontFootnote` (12) | `weightRegular` | 说明、风险提示 |
| 说明 / Caption | `th.fontCaption` (11) | `weightRegular` | 占位、元信息（最小可读字号） |

- 最小可读字号为 `fontCaption`(11)；低于该字号的信息必须加粗或放大，不得用细体压到不可读。
- 字重只用令牌：`weightRegular 400 / Medium 500 / Semibold 600 / Bold 700`；避免极细/纤细字重。
- 字样数量保持克制：字体家族走 `th.fontFamily` 回退链（Segoe UI → 各语言 CJK → 通用 sans-serif），不为单一界面混入多种自定义字体。
- 放大系统字体时维持相对层级：标签页/导航标题不随正文等比放大，核心正文与数字优先可读。

### 6.2 行距与换行

- 多行正文用宽松行距；受限列表行内多行用紧凑行距；三行及以上文本即使高度受限也不压成超紧行距。
- 文本允许折行（`wrapMode: Text.Wrap` / `WrapAnywhere`），关键信息不裁成省略号除非空间确实不足。

## 7. 材质、层级与阴影

- 本项目不使用 Apple Liquid Glass；分层靠「背景色阶 + 1px 边框 + 极轻阴影」表达前后关系。
- 卡片阴影走 `th.shadowOpacityCard` / `shadowElevCard`，控件阴影走 `shadowOpacityCtrl`；阴影保持极轻，不用重投影制造拟物凸起。
- 磨砂/半透明只用于浮层、遮罩、顶栏等功能层；内容层卡片用不透明 `card` 底色，保证文字可读。
- 抬升层级时优先靠色阶与边框，而不是加大阴影或圆角。

## 8. 无障碍（强制项）

- **触控目标**：可点控件命中区域 ≥ `th.touchTarget`（44 dp 见方）；图标按钮四周留内边距，点按不必精确落在图标像素上。
- **对比度**：按 §5.2 执行；深色/浅色分别复核，不只在一种外观下检查。
- **可感知性**：信息不只靠颜色传达，补充图标 + 文字；图标按钮必须有 `Accessible.name`，按钮角色标注 `Accessible.role: Accessible.Button`。
- **动态字号**：布局跟随 `th.uiScale / fontScale` 缩放，不写死固定高度导致放大后裁切；最小字号见 §6.1。
- **键盘可达**：主表单支持回车提交；弹窗/操作可被键盘 Esc/取消关闭；可聚焦控件有 `focusRing` 可见焦点态。
- **容错**：误操作后可返回上一状态；破坏性操作提供明确取消出口（见 §9.2）。

## 9. 组件规范

### 9.1 按钮（BaseButton）

- 角色与类型对应：

| HIG 角色 | 项目 `type` | 视觉 | 使用规则 |
|---|---|---|---|
| 主要 Primary | `primary` | 主色填充 + 深字 | 每个视图/表单最多一个主按钮，分配给最可能执行的非破坏操作；响应回车确认 |
| 次要 Secondary | `secondary` | 透明 + 细轮廓 | 辅助操作；同一行与主按钮等高 |
| 幽灵 Ghost | `ghost` | 纯文字 | 弹层内取消、低权重操作 |
| 危险 Destructive | `danger` / `danger-ghost` | 红填充 / 红字红边 | 不可逆破坏操作；**禁止**把危险操作设成主按钮样式 |
| 取消 Cancel | `ghost`（取消语义） | 纯文字 | 永远提供，且不设为默认按钮 |

- 必须有按压/悬停/禁用/忙碌四种状态；禁用态用透明度与灰阶区分，忙碌态用内置活动指示器（`busy`）并可保留标签（如「正在登录…」）。
- 主操作在纵向表单中优先横贯宽度；同行多按钮等高、间距一致。
- 按钮标签用一两个词的动词/动词短语，描述选择后的结果；不用「是/否」这种模糊词；不解释按钮自身用途。
- 图标按钮图片与边缘留约 10px 内边距；需要文字标签时置于图标下方。

### 9.2 提醒弹窗（AppDialog）

- **谨慎使用弹窗**：只用于打断当前任务也必须知道的关键信息（不可逆破坏、安全风险、确认购买/登出）；纯信息优先用页内指示符/标签/占位态表达，不为可撤销的常见操作弹弹窗，不在应用启动时弹弹窗。
- 结构：标题（具体、完整、不超过两行，不用「错误」+ 错误码这种空标题）→ 可选简短描述（完整句子、中立不指责）→ 最多三个按钮。
- 按钮：最可能选择的操作排在右侧/末尾；「取消」排在左侧/底部且不设默认；破坏性操作用危险样式并必须附带取消出口。
- 文案直接、中立、平易近人；避免拐弯抹角或指责用户。
- 提供键盘关闭方式（Esc / 取消按钮）。

### 9.3 导航与层级

- 导航位置与文案全应用一致；返回路径可预测，子页有明确返回入口。
- 不强制线性流程：用户可在页面间自由跳转；引导性步骤可跳过或退出。
- 当前所在位置通过标题、选中态、面包屑/返回层级明确表达；深层级不超过必要层数。
- 底部标签/侧边项的选中态用主色 + 图标 + 文字双重指示，不靠纯色块单独区分。

### 9.4 卡片与列表（BaseCard / DeviceCard / DeviceItem / NavEntryRow / KeyValueRow）

- 同类条目复用同一卡片结构：图标/头像 → 主标题 → 副标题/状态 → 键值明细；不在同一列表里混用两套版式。
- 行内主次信息分层：主标题 `textPrimary + Semibold`，副标题 `secondaryLabel`，元信息 `muted/tertiaryLabel`。
- 列表间距、行高、分隔线一致；空列表用空态说明 + 可操作下一步，不留白屏。
- 只读信息用静态行展示，不伪造可点控件。

### 9.5 表单（BaseTextField / BaseSwitch / BaseComboBox）

- 输入框高度走 `th.inputHeight`(40)；标签在上、占位提示在框内；校验错误用危险色 + 文案说明，不只标红框。
- 开关（BaseSwitch）轨道/圆点状态清晰，关闭轨用 `th.trackOff`，选中用主色；开关旁写清它控制什么。
- 表单主操作可回车提交；输入中不打断用户，提交后给忙碌态与结果反馈。

### 9.6 反馈、加载与空态

- 任何超过瞬时的操作必须有反馈：按钮 `busy`、骨架屏（`BaseSkeleton`）、进度指示或状态文案；不让用户面对无响应界面。
- 首次拉取且暂无条目时显示骨架，避免把加载中误读成空列表；加载失败给原因 + 内联重试。
- 网络/会话/外网三类状态（见 `UI-DESIGN-SPEC.md`）分开展示，不合并成一个指示灯或一条矛盾文案。
- 过渡动画时长走令牌：`durationFast 150 / durationNormal 200 / durationSlow 240`，缓动自然；不用超长或弹跳动画。

## 10. HIG ↔ 项目令牌/组件映射速查

| HIG 概念 | 项目落点 |
|---|---|
| 系统色 / 语义色 | `th.primary / success / warning / danger / disabled` 及对应 `*Fill` |
| 文字层级 | `th.textPrimary / text / secondaryLabel / tertiaryLabel` + `th.font*` 字号组 |
| 间距网格 | `th.sp1…sp16`、`pageMargin / cardPadding / cardSpacing` |
| 圆角 | `th.radiusBadge / radiusControl / radiusCard / radiusPill` |
| 触控目标 | `th.touchTarget`（44 dp） |
| 响应式断点 | `th.narrow/compact/wideBreakpoint` |
| 深色/浅色适配 | `Theme.isDark` 双态令牌；`th.mode / systemDark` |
| 按钮角色 | `BaseButton.type = primary / secondary / ghost / danger / danger-ghost` |
| 弹窗 | `AppDialog`（标题/描述/≤3 按钮/取消/危险样式） |
| 卡片/列表 | `BaseCard / DeviceCard / DeviceItem / NavEntryRow / KeyValueRow / BaseBadge` |
| 输入与开关 | `BaseTextField / BaseSwitch / BaseComboBox` |
| 加载/空态 | `BaseSkeleton`、页内空态文案 + 重试按钮 |
| 动效 | `th.durationFast / Normal / Slow` |
| 字体回退 | `th.fontFamily`；字重 `th.weightRegular/Medium/Semibold/Bold` |

## 11. 代码评审 Checklist（逐项核对）

- [ ] 颜色/字号/间距/圆角/尺寸/动效全部取自 Theme 令牌，无写死色值与 px 魔法数字
- [ ] 状态色语义未混用；颜色之外有图标或文字佐证状态
- [ ] 文本对比度满足 WCAG AA，深色/浅色均复核；最小字号 ≥ 11，未用不可读细体
- [ ] 可点控件命中 ≥ 44 dp，图标按钮有内边距与无障碍名称
- [ ] 按钮角色正确：主按钮唯一且非破坏性；危险操作不用主按钮；取消不设默认
- [ ] 弹窗仅用于关键/不可逆场景；标题具体、按钮 ≤3、含取消出口、可键盘关闭
- [ ] 加载中有骨架/忙碌/进度反馈；失败有原因与重试；无无响应静默界面
- [ ] 布局在窄/宽断点重排，字体放大不裁切；同类条目版式一致
- [ ] 信息不只靠颜色传达；可聚焦控件有可见焦点环，主表单支持回车提交
- [ ] 未发明新隐喻控件；新组件行为对齐仓库既有同类页面

## 12. 已知偏差与边界

- **非 Apple 平台**：本项目运行在 Windows / Linux / Android / macOS，HIG 中 visionOS、watchOS、tvOS 专属规则（球形按钮、玻璃材质、遥控器导航等）不适用；触控目标、对比度、反馈与层级要求照常执行。
- **Qt Basic 样式**：项目强制 Basic 样式以允许自定义控件外观；系统原生控件的自动无障碍/动态字体行为需在 QML 侧显式补齐（`Accessible.*`、令牌缩放）。
- **字体**：不内嵌 SF Pro；使用 Segoe UI + CJK 回退链，字级与行距参照 HIG 文本样式表校准。
- **暗色基底**：项目以暗色 SaaS 控制台为基准设计，浅色为派生；HIG 推荐的浅色优先语境在本项目按双态同等校验处理。
- **规划中能力**：三级权限、P2P 传输、异步吊销等尚未落地，其界面入口须标注规划态，不呈现为可用功能。

## 13. 关联文档

- `docs/UI-DESIGN-SPEC.md`：项目专属交互状态隔离、分组与禁忌行为规范
- `docs/UI-AUDIT-QML.md` / `docs/UI-AUDIT-STYLE.md`：既有 QML 界面审查记录
- `docs/AUDIT-2026-11-29.md`：最近一轮健康度审计与遗留分级
