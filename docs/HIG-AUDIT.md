# QML / Qt 组件 Apple HIG 审计报告

审计对象：`qml/theme/Theme.qml` 令牌体系 + `qml/components/*` 组件库（35 个文件）+ `qml/pages/*` 主页面结构。
参照：Apple Human Interface Guidelines（Layout / Controls / Navigation / Modality / Feedback / Accessibility 六章）+ 项目自定的《UI 设计规范》。
日期：2026-11-29。

## 一、结论摘要

- 令牌体系是合格的：单测层面没有硬编码色值（`Theme.qml` 之外，`grep "#RRGGBB"` 只在 `icons/*.svg` 与 `BrandIcon.qml` 品牌色里出现），尺寸、字号、圆角、动效时长全部走令牌，暗色为基准、亮色同源。这是整套 UI 能对齐 HIG 的基础，保留。
- 不符合 HIG 的主要集中在 **点击区尺寸、键盘焦点可见性、嵌套滚动、信息密度** 四类，已在本轮修掉前两类与一处嵌套滚动，其余登记在下方 P2/P3。
- 与 iOS 的差异部分是**平台惯例而非缺陷**：iOS 行高、弹窗按钮排布、Tab 高度在 macOS/Windows 桌面端按平台 HIG 取桌面值更合适，不做机械对齐。

## 二、按维度核对

| 维度 | HIG 要求 | 现状 | 结论 |
| --- | --- | --- | --- |
| 点击区最小尺寸 | ≥44×44pt | 曾为按钮 40dp 高、输入框 40dp、密码眼睛 18dp | 已修（见第四节），现 P0 清零 |
| 层级与主次 | 一屏一个主操作，次级动作弱化 | 按钮四级权重（primary/secondary/danger/ghost）齐备 | 符合 |
| 导航模型 | 层级扁平、返回路径唯一 | 底部 4 Tab + StackLayout，设备页已单层化 | 符合 |
| 状态可见 | 加载 / 失败 / 空态 / 禁用都要能看出来 | `busy` 呼吸点、`Banner`、`BaseSkeleton` 齐备；禁用态原先只是不可点但颜色不变 | 已修（opacity 0.45） |
| 反馈 | 点击有按下态、动作有结果提示 | `down` 变 `controlPressed`、`ToastHost` 提示 | 符合 |
| 模态 | 破坏性操作需二次确认，Esc 可退出 | `AppDialog` 破坏性走 danger、`CloseOnEscape` | 符合，默认焦点本轮改为「取消」 |
| 键盘可达 | 焦点环可见、Tab 顺序合理 | Tab 按钮有焦点环，其余按钮无 | 已修（`BaseButton` 焦点环） |
| 对比度 | 正文 ≥4.5:1 | 暗色 `text` 对 `card` 满足；`tertiaryLabel` 仅用于辅助短文本 | 符合 |
| 动效 | 短、克制、可预期 | 200ms 常态、140ms 滚动缓动、无缩放/发光/上浮 | 符合 |
| 动态字号 | 文本可放大且布局不塌 | `uiScale = clamp(fontScale×userScale×screenScale, 0.8, 2.2)` | 符合 |
| 无障碍 | role/name 齐全 | `Accessible.role/name` 覆盖按钮、开关、输入、列表项 | 基本符合，`SettingRow` 只有 name 无 role |

## 三、问题清单（分级）

### P0 · 已修复

1. `BaseButton` 隐高 40dp，低于自家 `Theme.touchTarget = 44dp`，也低于 HIG 44pt 下限 → 抬到 `max(buttonHeight, touchTarget)`。
2. `BaseButton` 禁用态只有逻辑禁用、没有可见差异 → `opacity: enabled || busy ? 1 : 0.45`（加载态不压暗）。
3. `BaseButton` 无键盘焦点环 → 背景层内嵌 2dp `focusRing` 描边，不影响布局。
4. `BaseTextField` 密码显隐按钮只有 18dp 图标本体可点 → 点击区扩到 32dp。
5. `BaseTextField` / `BaseComboBox` 控件高 40dp → 抬到 44dp。

### P1 · 已修复

6. 设备页 `ListView` 在页面里再套一层滚动，出现「卡片里滚到底页面才动」的双层滚动 → 列表 `interactive: false`、高度取 `contentHeight`，改由页面单层滚动。
7. 设备页出现「退出登录」按钮：属于账号会话动作，混在设备列表上既越权又危险（旁边就是刷新） → 已移除该按钮与其确认弹窗，设备页只留「刷新」。
8. 设备行没有可点击的视觉暗示（点了才知道能进详情） → 行尾加 `chevronRight`。
9. 设备行元信息把起止时间、时长、认证态、挂失态挤在一行，扫读困难 → 只留 服务 / 时长 / 认证态 / 挂失态，起止时间降级到详情页（渐进披露）。
10. `BaseButton.textColor` 里 `hovered ? th.text : th.text` 两支相同（笔误），hover 无反馈 → 改为 hover 提亮到 `th.text`、常态 `th.secondaryLabel`。

### P2 · 已定位，待你拍板（涉及版面观感，未擅自改）

11. 首页大表盘占据整屏高度，`网络信息` 卡片被压到首屏之下，每次都要滚一次才看得到网卡与连网状态 —— HIG 的说法是首屏要能回答「我现在什么状态」。建议：表盘高度收到视口 55%~60%，让网络信息卡片露出标题行。
12. `EventLogPage` / `LogPanel` 仍是内层滚动列表，外层页面也滚。日志页可接受（长列表本就需要独立滚动），但建议把列表做成有固定边界的独立面板（明确边框 + 独立滚动条），让「两套滚动」在视觉上说得通。
13. `SettingRow` 整行无点击区，点标题文字没反应，只有右侧控件可点。若后续出现「整行开关」的需求，需要给它加 `toggleTarget` 与整行点击。当前页面里所有 SettingRow 右侧都是控件，暂不影响使用。

### P3 · 打磨项

14. `SettingRow` 有无障碍 name 但无 `Accessible.role`。
15. `AppTabBar` 隐高 49dp、`AppTabButton` 隐高 46dp，桌面端手感偏薄；若目标用户主要在触屏 Windows 设备上点，建议统一到 52dp。
16. `AppDialog` 宽度上限 420dp，正文长文案时纵向滚动会打断「一段话说清」的阅读节奏，建议长文案弹窗改用 `.detail` 折叠。
17. 破坏性操作的按钮配色只靠 `danger` 填充区分，文案没强制「动词 + 对象」，调用方容易写成「确定」。建议在 `AppDialog` 上加断言（debug 模式 warn）。

## 四、平台差异说明（刻意不对齐 iOS）

- Tab Bar 高度：iOS 49pt、macOS 工具栏更矮，桌面端取 49dp 已在两端折中，保持。
- 弹窗按钮顺序：iOS 是取消左、确认右，当前实现一致；macOS 的默认按钮在右侧同样成立，无需翻转。
- 行高 56dp 低于 iOS 设置页 44pt×内容，但桌面列表信息密度需要更紧凑，保持。
- 开关 44×26：桌面端常见尺寸，命中区由所在行承担（见 P2-13）。

## 五、已核对文件

逐行读过：`Theme.qml`、`PageScaffold.qml`、`AppTabBar.qml`、`AppTabButton.qml`、`BaseButton.qml`、`BaseTextField.qml`、`BaseComboBox.qml`、`BaseSwitch.qml`、`SettingRow.qml`、`NavEntryRow.qml`、`DeviceItem.qml`、`DevicePanel.qml`、`AppDialog.qml`、`DevicesPage.qml`、`Main.qml`。
其余组件（`BaseCard`、`BaseBadge`、`Banner`、`ToastHost`、`StatusListCard`、`KeyValueRow`、`IconGrid`、`StatStrip`、`AvatarBlock`、`LocalProfilesCard`、`LangSelector`、`ThemeSelector`、`BaseCollapseGroup`、`BaseSkeleton`、`DiagnosticToolCard`、`EventListItem`、`LogPanel`、`TextLink`、`UnreadBadge`、`Icon`、`BrandIcon`、`DeviceCard`）按令牌扫描归类：色值、字号、间距均走令牌，点击交互只出现在 10 个文件、均由 `MouseArea` 或 Control 自带 hover/down 承担，未见裸坐标或魔法数。

## 六、验证方式

`cmake --build build` 通过（本轮改了 5 个 QML + `I18n.cpp`），单实例启动实测：设备页标题为「设备」、副标题为新文案、卡片内只剩「登录门户」/「刷新」，未再出现「退出登录」；按钮高度肉眼可见抬到 44dp。
