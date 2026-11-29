# UI 规格落地对照与缺口清单 / UI Spec Gap Report

- 规格基线：`docs/UI-DESIGN-SPEC.md`（《gdei-connect 终极 UI/UX 交互设计规范》，固定色板、风险分级、页面二分分组、高危二次确认）
- 落地日期：2026-11-25（CST, UTC+8）；设备页 Tailscale 观感对齐：2026-11-26（CST, UTC+8）
- 落地范围：现有后端字段可支撑的呈现层重构；依赖新增后端能力的工具集与数据解析单列缺口，不在本轮臆造判定。

## 本轮已落地（首页环形表盘重构，2026-11-26）

> 参照深色 VPN 应用首页重做概览页；纯呈现层，后端暂不产出的字段（在线时长、上下行速率）一律不伪造计时 / 速度行。

| 规范条目 | 落地情况 | 落点 |
| ---- | ---- | ---- |
| 首页状态呈现 | ✅ 移除原网卡 / 会话 / 探测三张状态卡；顶部居中状态胶囊（在线绿「已连接」/ 离线红「未连接」，带状态圆点）+ 环形表盘主操作：外环轨道 + 四枚装饰彩点（绿 / 蓝 / 橙 / 灰），内圆电源大圆钮在线 success 绿、离线 primary 蓝，busy 时转圈并置灰 | `qml/pages/OverviewPage.qml` |
| 网络信息卡默认全展开 | ✅ 去掉「查看详情」折叠；本机局域网 / 校园出站网卡 / 认证出口 / 诊断字段（接口内核名、网关、子网比对）全部平铺；刷新网卡信息与连通测试仍为两个独立按钮 | `qml/components/NetworkInfoCard.qml` |
| 本地认证配置入口 | ✅ 网络明细下方保留本地认证配置大方框（添加 / 选择 / 编辑 / 删除 + 删除确认弹窗） | `OverviewPage.qml`、`LocalProfilesCard.qml` |
| 断开二次确认 | ✅ 大圆钮在线态走退出会话二次确认弹窗，保留本地配置；离线未登录先弹登录层，已登录直接连接 | `OverviewPage.qml`（`logoutDialog`） |
| 状态文案四语言 | ✅ 新增 `home.online` / `home.offline` 词条，概览副标题 `overview.subtitle` 四语种改写 | `src/core/I18n.cpp` |

> 说明：后端无在线时长、流量速率字段，参照图中的计时与 Download / Upload 行未照搬；旧三态状态卡组件文件已无引用，仅留源码树待清理。

## 本轮已落地（内网发现页与设备档案，2026-11-26）

> 设计说明与协议细节见 `docs/LAN-DISCOVERY.md`；本节只登记「界面落点」。

| 规格条目 | 落地情况 | 落点 |
| ---- | ---- | ---- |
| 发现页独立子页 | ✅ 主栈索引 11，父 Tab 归「发现」；发现页新增「内网发现」入口 | `qml/pages/LanDiscoveryPage.qml`、`qml/pages/DiscoverPage.qml`、`qml/Main.qml` |
| 运行状态与通道可见 | ✅ 运行开关、Portal 前通道状态（含 bind 53 失败原因）、本机地址、设备统计条（总 / 可信 / 非可信） | `LanDiscoveryPage.qml`、`src/app/LanDiscoveryController.*` |
| 昵称持久化 | ✅ 昵称输入 + 保存，写入 `ConfigStore.discoverNickname` 并即时同步到广播身份 | `LanDiscoveryPage.qml`、`src/core/ConfigStore.*` |
| 风险显性告知 | ✅ 非可信节点橙色徽标、顶部警示条、全部/可信/非可信三档过滤；自身条目另有「本机」徽标 | `LanDiscoveryPage.qml`、`src/core/I18n.cpp` |
| 列表 → 详情 | ✅ 行可点击并高亮，按 IP 记住选中项（列表刷新后跟随）；详情卡 31 行 `KeyValueRow`，空值统一「—」 | `LanDiscoveryPage.qml` |
| 设备档案全字段呈现 | ✅ 厂商、系统推断、对端系统/架构/客户端版本、网关、MAC/对端 MAC、主机名、昵称、工作组、NetBIOS 名称表、对端网卡、开放服务、mDNS 服务、Web 头、页面标题、证书 CN、SSH 横幅、UPnP 型号/厂商/头/描述地址、设备 ID、班级 ID、能力标记、运行时长、来源、首次/最后在线、信任状态 | `LanDiscoveryPage.qml`、`src/app/LanDiscoveryController.cpp` |
| 设备页三源合并 | ✅ 「设备」页改渲染 `app.deviceMerge.devices`（门户 + 发现 + 本地台账），并提供已核实 / 历史 / 在线计数 | `qml/pages/DevicesPage.qml`、`src/app/DeviceMergeController.*` |
| 自动开始发现 | ✅ 默认开启 `discoverAutoStart`，captive 在线或应用会话已登录时自动 `start()` | `src/main.cpp`、`src/core/ConfigStore.*` |
| 四语言文案 | ✅ `lanDiscovery.*` 共 70+ 键，简中/繁中/英/日四套齐备 | `src/core/I18n.cpp` |
| QML 模块登记 | ✅ 发现页登记进 `qt_add_qml_module` 的 `QML_FILES` | `CMakeLists.txt` |

**刻意未做的对照项**：截图式「中继延迟 / TLS 证书」类指标不适用（本机二层直连、无中继）；端口探测与 SSDP 默认开启这一点仍待拍板，未擅自改为默认关闭。

## 一、本轮已落地（设备页 Tailscale 观感对齐，2026-11-26）

> 对照 Tailscale 移动端设备列表与单机详情长截图改造；纯呈现层骨架，后端暂不产出的字段一律留「不可用」占位，不臆造判定。

| 规范条目 | 落地情况 | 落点 |
| ---- | ---- | ---- |
| 未登录占位态（对齐 Tailscale “Not connected”） | ✅ 未认证先居中展示电源图标 + 标题 + 说明 + 连接按钮；点击连接后才展开验证码表单；退出登录 / 会话失效自动收回占位首屏；认证通过后才展示设备列表与刷新 / 退出按钮 | `qml/components/DevicePanel.qml`、`src/core/I18n.cpp`（`devices.notConnected.title/hint`） |
| 设备条目平铺（状态点 + 名称 + 地址） | ✅ 条目可点击；左侧在线绿点 / 离线灰点 + 品牌图标；名称兜底 `device.name → deviceType → 未知设备`；地址兜底 `ip → mac → 不可用`；次要信息行展示服务 / 时间 / 时长 / 状态 | `qml/components/DeviceItem.qml` |
| 设备详情页骨架（对齐 Tailscale 单机详情） | ✅ 标题区（状态点 + 名称 + IP + 置灰的分享 / 设置占位按钮）；设备详情、属性、地址、客户端连通性、子网路由、路由设置、设备状态、服务端口共八组卡片；后端未产出字段统一「不可用」占位 | `qml/pages/DeviceDetailPage.qml` |
| 列表 → 详情点击链路与路由 | ✅ `DevicePanel.deviceClicked` → `RemoteDevicesPage.openDeviceRequested` → 主栈索引 10，携带 `selectedDevice`，返回回到设备子页；底部 Tab 高亮归属「设备」 | `qml/components/DevicePanel.qml`、`qml/pages/RemoteDevicesPage.qml`、`qml/Main.qml` |
| 占位操作按钮置灰能力 | ✅ `BaseButton` 补 `interactive` 开关（`enabled: !busy && interactive`）；尚未实现的分享 / 设置入口先置灰保留，不绑定动作 | `qml/components/BaseButton.qml` |
| 详情页与占位态四语言文案 | ✅ `detail.*` 分组键与占位态文案补齐简中 / 繁中 / 英 / 日四套字典 | `src/core/I18n.cpp` |
| QML 模块清单登记 | ✅ 新详情页登记进 `qt_add_qml_module` 的 `QML_FILES`，纳入打包模块 | `CMakeLists.txt` |

**本轮刻意未搬的对照项**：Tailscale 截图中的 RELAYS 中继延迟、TLS 证书两组未纳入——本项目为校内二层 P2P 直连，不经 DERP 类中继、不签发 TLS 证书，概念不适用。

## 二、上一轮已落地（终极规范对齐，2026-11-25 第二轮）

| 规范条目 | 落地情况 | 落点 |
| ---- | ---- | ---- |
| 固定状态色板（不许自定义） | ✅ 浅色态对齐规范 hex：绿 `#10B981`、黄 `#F59E0B`、红 `#EF4444`、蓝 `#3B82F6`、灰 `#9CA3AF`；深色态取同色相 400 级提亮保证对比度 | `qml/theme/Theme.qml` |
| 首页禁止红色下线高危按钮 | ✅ 概览移除登出高危按钮与本地配置卡；下线 / 注销操作归仪表盘，概览只留状态、保活、快捷诊断、告警、网络信息 | `qml/pages/DashboardPage.qml`、`qml/Main.qml` |
| 设备管理本地 / 云端二分分组 | ✅ 「本地认证配置」组（本机账号数据，含添加 / 列表 / 空态）与「校园网在线设备」组（服务器当前登录设备，入口进门户设备页）各带分组标题与说明文案 | `qml/pages/DevicesPage.qml` |
| 高级参数小字解释（小白易懂） | ✅ 五项数值参数（最短/最长间隔、离线判定次数、连接超时、探测超时）补大白话说明；探测地址与编码沿用既有 hint | `qml/pages/AdvancedSettingsPage.qml` |
| 高危项二次确认与视觉分级 | ✅ 证书校验跳过开启前弹二次确认，取消则开关复位；注销本地配置改红色实心高危按钮，与下线账号的红描边幽灵按钮隔离区分 | `AdvancedSettingsPage.qml`、`qml/pages/AccountDashboardPage.qml` |
| 保活开关 / 无事件占位文案 | ✅ 开关名「自动保活（掉线自动重登）」；无事件占位「暂无网络异常事件」，四语言对齐 | `src/core/I18n.cpp` |

## 二、上一轮已落地（页面拆分与高级设置，2026-11-25 第一轮）

### 页面拆分与导航（P16、P18、P19、P21）

| 规格条目 | 落地情况 | 落点 |
| ---- | ---- | ---- |
| P16 业务数据与设置分页，移除原「我的」Tab | ✅ Tab 由三改四；本轮再次重构为 **主页 / 设备 / 发现 / 账号**：账号业务数据归账号页，偏好与系统入口并入账号页，网络诊断工具提升为发现 Tab | `qml/components/AppTabBar.qml`、`qml/Main.qml` |
| P18 设置页分组边界 | ✅ 拆「基础偏好」「系统」两张 Card，各带分组标题，不再平铺一长串；原设置页内容已并入账号页 | `qml/pages/AccountDashboardPage.qml` |
| P19 高级设置为设置内子页面，不与语言 / 外观平级 | ✅ 高级设置走跳转子页（栈索引 5），账号页仅列入口行 | `AccountDashboardPage.qml`、`Main.qml` |
| P21 下拉选择与页面跳转控件图标区分 | ✅ 语言 / 外观下拉使用自身指示图标；页面跳转统一用 `chevronRight`，两套不混用 | `AccountDashboardPage.qml` |
| P14 未读红点落点 | ✅ 事件未读角标挂账号 Tab | `AppTabBar.qml` |

### 仪表盘数据展示（P17、P20）

| 规格条目 | 落地情况 | 落点 |
| ---- | ---- | ---- |
| P17 余额可刷新，失败展示原因与重试，禁止静态「暂无法获取」 | ✅ 余额卡带刷新按钮（busy 转圈）；无值时优先展示 `account.lastMessage` 失败原因，仍无消息再回退不可用文案；不写死静态占位 | `qml/pages/AccountDashboardPage.qml` |
| P20 账号卡片状态标签 | 🟡 已做正常 / 会话失效 / 未知三态标签与对应状态色；「账号受限」「设备超限」标签与本次在线时长待门户会话接口回填（见 G5） | `AccountDashboardPage.qml` |

### 高级设置分组、校验与风险隔离（P22–P28）

| 规格条目 | 落地情况 | 落点 |
| ---- | ---- | ---- |
| P22 四组可折叠面板，默认折叠 | ✅ 编码与安全 / 保活策略 / 超时参数 / 探测地址配置四组 `DisclosureGroup`，默认 `opened:false` | `qml/pages/AdvancedSettingsPage.qml` |
| P23 数值与间隔 / URL 边界校验 | ✅ 保存时统一 `validate()`：所有时间、次数 >0，最小保活间隔 < 最大间隔，URL 匹配 `^https?://.+`；非法输入弹错误提示，不写入配置；数值框配 `IntValidator` 范围 | `AdvancedSettingsPage.qml` |
| P24 高危选项强隔离 + 红色风险提示 | ✅ 「跳过证书校验」归入编码与安全组，开启时下方红色风险文案提示中间人风险 | `AdvancedSettingsPage.qml` |
| P25 探测地址作用说明 + URL 格式校验 | ✅ 外网连通探测地址、账号会话健康检查地址各附小字用途说明；URL 格式纳入保存校验 | `AdvancedSettingsPage.qml` |
| P26 发包编码「自动探测」默认首选 | 🟡 下拉模型 `AUTO/ASCII/GBK/UTF-8`，默认 AUTO 并本地化「自动探测」；后端归一化识别 `AUTO/AUTODETECT`，AUTO 暂按 UTF-8 兜底序列化；真正响应页 charset 嗅探回填未做（见 G4） | `AdvancedSettingsPage.qml`、`src/core/ConfigStore.cpp`、`src/core/FormEncoding.cpp` |
| P27 一键重置默认配置 | ✅ 底部「重置为默认配置」按钮，二次确认后 `resetToDefaults()` 批量复位出厂参数并同步本地暂存 | `AdvancedSettingsPage.qml`、`src/core/ConfigStore.cpp` |
| P28 竖屏折叠适配 | ✅ 四组默认折叠降低单屏密度；数值 / URL 在紧凑断点下列排列，横屏双列铺开 | `AdvancedSettingsPage.qml` |
| 4.10 语言配置与网络编码隔离 | ✅ `requestEncoding` 与 i18n `lang` 为独立配置项，不共用变量；切换语言不影响编码解析 | `src/core/ConfigStore.*`、`src/core/I18n.cpp` |

## 二、前一轮已落地（呈现层，2026-11-24）

| 规格条目 | 落地情况 | 落点 |
| ---- | ---- | ---- |
| 三层状态独立计算、独立渲染，禁止矛盾组合 | ✅（2026-11-24 旧版）概览曾拆为网卡层 / 会话层 / 探测层三行；2026-11-26 首页重构后三态卡已移除，改为单状态胶囊 + 环形表盘，三层独立判定逻辑仍保留在后端控制器 | `qml/pages/OverviewPage.qml` |
| 保活总开关只控后台轮询，不发登出请求 | ✅ 保活走 Switch，仅 `startKeepAlive` / `stopKeepAlive`；未登录离线时先弹登录层并复位开关 | `DashboardPage.qml` |
| 登出走按钮样式 + 二次确认，红色仅用于危险操作 | ✅ 下线 / 注销均走二次确认；本轮按终极规范从概览移除高危按钮，统一收口到仪表盘（见本轮表） | `qml/pages/AccountDashboardPage.qml` |
| 网络信息分「本机局域网」「校园认证出口」两组并标注 | ✅ 两组分别附内网 / 出口提示文案；网卡 IP 不再当校园 IP | `qml/components/NetworkInfoCard.qml` |
| 底层调试字段折叠到详情 | ✅（2026-11-24 旧版）曾收进「查看详情」折叠；2026-11-26 网络信息卡改为默认全展开，接口内核名、网关、子网比对等诊断字段与核心 IP/MAC 一并平铺，不再提供折叠 | `NetworkInfoCard.qml` |
| NAT 下对端 MAC 场景化文案 | ✅ 取不到时显示「NAT 路由环境下无法获取」，不再直出「未提供」 | `NetworkInfoCard.qml` |
| 刷新网卡与连通测试两个按钮分开 | ✅ 「刷新网卡信息」调 `network.refresh()`；「连通测试」调 `auth.refreshStatus()` | `NetworkInfoCard.qml` |
| 四态状态色令牌 | ✅ 绿正常 / 琥珀半残 / 蓝探测中 / 红错误；`info`（探测中蓝）语义别名 | `qml/theme/Theme.qml` |
| 主页诊断入口 | ✅ 「快速连通测试」（原地探测）+「进入网络诊断」（跳转发现 Tab 的诊断页） | `DashboardPage.qml`、`Main.qml` |
| 主页最近一条告警 + 未读红点 | ✅ 主页展示事件模型最新一条；点击进事件记录页 | `DashboardPage.qml` |
| P15 浅色 / 深色预留 | ✅ 三态主题（跟随系统 / 浅色 / 深色）此前已落地 | `Theme.qml` |

## 二、待后端 / 新增能力补齐的缺口

### P1 — 阻断验收清单的核心项

| 编号 | 缺口 | 现状 | 依赖 |
| ---- | ---- | ---- | ---- |
| G1 内置中文字体资源 | ❌ 未打包字体；QML 未显式指定字体族回退链，精简 Linux / Android 系统可能出方框 | 需下载可商用 Noto Sans SC（建议子集化控制体积）入 qrc / CMake 资源，`QGuiApplication` 加载并设置全局字体回退链（内置 → 同语言系统字体 → 通用） |
| G2 半连通（半残）后端判定 | 🟡 UI 已备琥珀 `warning` 色，但后端无独立「半连通」状态字段；现仅有 Online / Offline / Authenticating / Error / Unknown | 需探测层补短超时 TCP 应用层探测 + 大包 / 时延判定，输出半残态；UI 不臆造该判定 |
| G3 诊断页工具集（规格 3.7 八项） | ❌ 诊断页目前仅嵌日志面板；除日志导出、HTTP 探测雏形、编码 codec 雏形外均缺 | 见下表逐项；需新增异步后端任务，结果写入全局日志队列 |
| G4 编码调试入口 UI 与 charset 嗅探回填 | 🟡 后端有编码探测雏形，发包编码已支持 AUTO 归一化（暂 UTF-8 兜底）；诊断页未展示「探测到的门户编码 + 转换结果」，响应页 charset 嗅探回填未做 | 需登录流程回填探测结果并暴露到控制器属性，诊断页展示；AUTO 真正自动识别前不宣称已嗅探 |
| G5 仪表盘账号信息 / 套餐流量 / 在线时长 / 受限状态 | ❌ 仪表盘页已按现有字段呈现并留占位；`AccountPortalClient::parseProfile` 仍为空占位，余额 / 套餐 / 时长 / 账号受限 / 设备超限状态未解析 | 需 8080 主页样本补齐解析；依赖抓包字段 |
| G6 友好网卡名 / 型号 / 驱动版本 | ❌ 后端 `NetworkInfoController` 仅有内核接口名、IP、掩码、MAC；无友好名、型号、驱动字段 | 需平台枚举（Windows 取友好名 / 型号 / 驱动；Linux / macOS 走对应接口）；AX201 命中指引已有雏形 |
| G7 本机网关字段 | ❌ 后端未读取默认网关；网络明细中网关暂显示「不可用」 | 需读系统路由表取默认网关 |
| G11 云端在线设备踢除与权限置灰 | ❌ 设备项现仅按 online / bound / history 分类标签展示；无可下线高亮操作与不可操作置灰 | 需门户踢人 / 下线报文抓包后再落 UI；当前不臆造下线按钮 |
| G12 设备详情页字段回填 | 🟡 详情页八组卡片骨架已就位；主机名 / 机器名 / 节点密钥 / 版本 / 创建者 / 标签 / 密钥有效期 / OAuth 客户端 / IPv6 / 直连端点 / 连通性（IPv6 / UDP / UPnP / PCP / NAT-PMP）/ 子网 / 退出节点 / 应用路由 / 设备状态 / 服务端口表均为「不可用」占位 | 需门户会话接口与本地诊断模块产出对应字段后逐项接线；门户无设备名字段，当前以设备类型兜底（见 P2 本地昵称项） |

### G3 诊断工具集明细（规格 3.7）

| # | 工具 | 现状 | 平台约束 |
| ---- | ---- | ---- | ---- |
| 1 | 多维度并行探测：DNS / DoH / DoT / TCP 握手 / HTTP 短请求，识别半连通 | ❌ 仅 HTTP 在线探测雏形 | 跨平台；禁止只 ping / 只查 DNS |
| 2 | 网卡型号 / MAC / 驱动版本，命中 AX201 弹指引 | ❌ 无型号 / 驱动；AX201 文字指引已在概览故障卡 | 跨平台枚举 |
| 3 | TCP Offload 检测 + 一键修复（Chimney / RSS / 自动调谐） | ❌ 未实现 | 仅 Windows，PowerShell `netsh`；非 Windows 隐藏入口 |
| 4 | DNS 对比：内网 DNS vs 公共 `223.5.5.5` 解析延迟 / 异常 | ❌ 未实现 | 跨平台 |
| 5 | 路由追踪 tracert / mtr，可视化节点与丢包位置 | ❌ 未实现 | 跨平台命令封装 |
| 6 | LibreSpeed 测速：上下行 / 延迟 / 抖动，结果入日志 | ❌ 未实现；对接自建测速节点 | 跨平台 |
| 7 | 日志导出 | ✅ 已有 `LogController.exportLog` | — |
| 8 | 编码探测 + 转换结果展示 | 🟡 codec 探测雏形在后端，UI 未接 | 跨平台 |

### P2 — 体验收尾项

| 编号 | 缺口 | 现状 |
| ---- | ---- | ---- |
| G8 骨架屏 / 加载动画系统化 | 🟡 主按钮 busy 有转圈；列表 / 探测等待未统一骨架屏 |
| G9 大屏横屏铺开自适应 | 🟡 现有 `dp` / `sp` / 紧凑断点与内容最大宽度；横屏双列铺开未专门调 |
| G10 图标矢量风格统一 | 🟡 现有 SVG 图标集；未系统对齐 Material 线宽 / 圆角规范 |
| G13 设备本地昵称覆盖 | ❌ 门户取不到主机名，条目与详情名称均以设备类型兜底；未支持本机给设备起昵称 | 昵称仅存本机本地配置，不广播、不做花名册；P2 体验项 |

## 三、合规边界（本轮与后续均遵守）

- 不做 HTTPS 抓包解密 / 全量流量抓包；仅认证相关调试预览。
- 不做端口 / ARP / 子网扫描；不引入代理、翻墙功能。
- 不新增清单外页面与功能；C++ 核心与 QML 严格分层，UI 改动不破坏认证与探测核心。
- 登出、踢设备等破坏性操作二次确认，默认不误踢本机。

## 四、待拍板口径（沿用历史审计，未在本轮擅自决策）

1. 登录门控：现状为「导航常驻 + 游客可浏览，受保护操作按需弹登录层」；是否改为「未登录强制跳转登录页」待确认。
2. ~~UI 风格~~ 已关闭：终极规范固定色板已落地（浅色对齐规范 hex，深色同色相提亮）。
3. 诊断工具集平台范围：先做 Windows 可用子集（`netsh` / `ping` / `tracert`），还是四平台一次性铺开，待确认。
4. 字体内嵌体积与来源：Noto Sans SC 全量 / 子集化、许可确认后再入包（规范列为强制，G1 仍未落地）。
