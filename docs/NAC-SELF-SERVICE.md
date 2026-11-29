# NAC 网络自助服务平台调研 / NAC Self-Service Portal Notes

> 来源：2026-11-22 对公网可访问登录页、未登录跳转行为与前端脚本的静态分析。
> Source: public-facing login pages, unauthenticated redirect behavior and frontend scripts analyzed from the public network.
> 最后核对 / Last reviewed：`2026-11-24`（CST, UTC+8）。
>
> **环境限制 / Environment caveat**：调研分两轮，均**未持有登录会话**——早期在校外公网静态分析，本轮改为校园网直连（本机 `10.0.146.65`）后再次匿名探测。登录后的功能页、AJAX 提交端点、上网明细查询接口与真实返回 JSON 均**未实测**；未登录访问受保护页面仅返回 `meta refresh` 跳回 `login.jsf` 或 `302` 跳登录，猜测的常见页面名多为 `404`。需在校内网（gdei-wifi）、已登录 WebVPN 会话，或由用户在已登录浏览器 F12 抓包后补抓，见第 7 节。
>
> **2026-11-23 二次匿名复核**：captive 上线后再次匿名探测 8080，`/selfservice/login.jsf`、`/mselfservice/login.jsf` 仍为 200 登录页，两套表单字段与 3.1 / 3.2 一致；受保护页依旧 `302` / `404` 跳登录。自助 Web 会话与 captive 准入相互独立、不共享登录态，必须在 8080 单独登录。登录后页面、AJAX 端点与返回结构仍未取得。
>
> **2026-11-24 路径与截图补充**：用户提供 17 个登录后 `.jsf` 路径（见 2.2）与在线终端列表/详情两张截图（字段见 4.8）。本轮仍为匿名无会话探测：16 个 `302` 跳登录，仅 `boundIpList.jsf` 返回 200 匿名空壳（结构见 4.9）。截图补全了在线终端/详情的字段名认知，但真实 DOM 选择器、AJAX 端点、踢人/解绑等写报文仍需登录态抓包。
>
> **合规红线 / Compliance**：账号余额、证件号码、电话、电子邮件、MAC 地址、在线记录等均为本人敏感信息，由客户端在用户登录后按账号**运行时拉取**，不得硬编码进仓库或文档；口令仅经系统密钥存储读取，不明文落盘、不写日志。本文档只记录**字段名与功能分层**，不记录任何真实取值。

## 1. 系统标识与技术栈 / System Identity & Stack

| 项 / Item | 结论 / Finding |
|---|---|
| 厂商 / Vendor | 新华三技术有限公司（H3C），页脚版权 `©2007-2021 新华三技术有限公司`；门户标题「广东二师网络自助服务平台」，页脚 `©2007-2023 广东第二师范学院` |
| 产品形态 / Product | H3C iMC 准入（EAD/NAC）用户自助服务台，含普通用户、设备管理用户、访客自助三类入口 |
| 服务容器 / Container | Apache-Coyote/1.1（Tomcat），HTTP 明文 `:8080` |
| Web 框架 / Framework | JSF（`.jsf` 后缀）+ PrimeFaces 3.5（PC 端主题 `imc-classic-blue`）；触屏端 ICEfaces 3.3 + PrimeFaces aristo |
| 前端依赖 / Frontend | jQuery、PrimeFaces ajax（`PrimeFaces.ab`）、Zepto（触屏端）；公共框架脚本 `imcCommonCompressed.js`、`imcComponent.js`、`ssv.js` |
| 会话标识 / Session | `JSESSIONID`（`HttpOnly`）、`oam.Flash.RENDERMAP.TOKEN`、JSF `javax.faces.ViewState`；ICEfaces 额外带 `ice.window`、`ice.view` |

## 2. 入口与上下文 / Entries & Contexts

| 用途 / Purpose | 地址 / URL | 未登录可达 / Public |
|---|---|---|
| PC 版登录 / PC login | `http://nac.gdei.edu.cn:8080/selfservice/login.jsf` | 是 |
| 触屏版登录 / mobile login | `http://nac.gdei.edu.cn:8080/mselfservice/login.jsf` | 是 |
| 访客管理自助 / guest self-service | `http://nac.gdei.edu.cn:8080/selfservice/mlogin.jsf` | 是 |
| 触屏版忘记密码 / mobile forget password | `http://nac.gdei.edu.cn:8080/mselfservice/user/forgetPassword.jsf` | 是 |
| 设备用户忘记密码 / device-user forget password | `http://nac.gdei.edu.cn:8080/selfservice/mail/devUserForget.jsf` | 是 |
| 公开 FAQ / public FAQ | `http://nac.gdei.edu.cn:8080/selfservice/preregister/unLoginFaqList.jsf` | 是（当前列表 0 条记录） |
| 登录后首页 / post-login home | `/selfservice/main/main.jsf`（代码 `SELF_PC_HOME_PATH` 暂用）；`/selfservice/index.jsf`、`index.xhtml` 为匿名空壳 | 否，未登录 `meta refresh` / `302` 跳 `login.jsf`；真实登录后首页路径待登录态复核 |

PC 登录页底部导航互链：`PC 版` ↔ `触屏版自助`、`访客管理自助`、`忘记密码`、`FAQ`。页面自述功能特性：**网络自助服务、网络故障报修、上网信息查询、终端设备管理**。

### 2.1 受保护页面前缀探测（未登录 302 跳 `login.jsf`）

未登录访问受保护页面，容器返回 `302 → /<context>/login.jsf`；不存在的页面返回 `404`。据此区分出以下受保护前缀（具体文件名仍需登录后菜单复核，`302` 可能是目录级会话过滤，不代表每个候选文件都真实存在）：

| 前缀 / 候选路径 | 上下文 | 探测结果 / Result |
|---|---|---|
| `/mselfservice/user/userInfo.jsf` | 移动 | 302 跳移动登录（用户信息） |
| `/mselfservice/user/feeInfo.jsf` | 移动 | 302（费用信息） |
| `/mselfservice/user/onlineDetail.jsf` | 移动 | 302（上网明细） |
| `/mselfservice/user/bindInfo.jsf` | 移动 | 302（绑定信息） |
| `/mselfservice/user/serviceInfo.jsf` | 移动 | 302（已申请服务） |
| `/mselfservice/user/modifyPassword.jsf`、`updatePassword.jsf` | 移动 | 302（修改密码） |
| `/selfservice/fee/feeInfo.jsf` | PC | 302 跳 PC 登录（费用信息） |
| `/selfservice/guest/guestList.jsf` | PC | 302（访客列表） |
| `/selfservice/guest/guestPreRegister.jsf` | PC | 302（访客预注册） |

移动版功能页集中在 `/mselfservice/user/` 目录；PC 端模块目录命名与移动版不同，匿名猜测多为 `404`，登录后需从左侧菜单/iframe `src` 取真实路径。

### 2.2 受保护路径匿名探测（2026-11-24，未登录会话）

> 环境：公网直连 `nac.gdei.edu.cn:8080`，匿名无会话；下列结果为 GET 首轮响应。`302 → login.jsf` 表示该前缀被会话过滤器拦截，**不代表文件一定存在**（可能是目录级过滤）；页面真实存在性、DOM 与 AJAX 仍需登录态复核。字段取值一律不落档。

| # | 路径 | 端 | 功能 | 匿名结果 | 备注 |
|---|---|---|---|---|---|
| 1 | `/mselfservice/onlineuser/onlineUserList.jsf` | 移动 | 在线终端列表（截图 1） | 302 → 移动登录 | 终端卡片：类型图标/文案、服务名、MAC、接入时间、接入时长；点进详情为踢人页，见 4.8 |
| 2 | `/mselfservice/snac/macList.jsf` | 移动 | 绑定 MAC 列表 | 302 → 移动登录 | 现有 `SELF_MAC_LIST_PATH` 取 `.xhtml` 变体，`.jsf` 文件名待登录态复核 |
| 3 | `/mselfservice/billdetail/billDetailList.jsf` | 移动 | 账单明细 | 302 → 移动登录 | 与 PC `fee/billDetail.jsf` 对应 |
| 4 | `/mselfservice/main/more.jsf` | 移动 | 更多菜单聚合页 | 302 → 移动登录 | 移动端导航入口 |
| 5 | `/selfservice/maintain/main.jsf` | PC | 维护主页 / 账户资料概览 | 302 → PC 登录 | 登录后主页真实路径仍待复核（现有 `SELF_PC_HOME_PATH` 暂用此值） |
| 6 | `/selfservice/maintain/modifyAcct.jsf` | PC | 修改账号资料 | 302 → PC 登录 | **写操作**；提交字段/校验待抓 |
| 7 | `/selfservice/fee/userFeeInfo.jsf` | PC | 用户费用信息（余额/应缴） | 302 → PC 登录 | 对应 4.5 |
| 8 | `/selfservice/fee/billDetail.jsf` | PC | 账单明细 | 302 → PC 登录 | 对应 4.6 |
| 9 | `/selfservice/fee/onlineDetail.jsf` | PC | 上网明细（在线历史/流量） | 302 → PC 登录 | 查询条件、分页/时间范围、返回列待抓 |
| 10 | `/selfservice/fee/paymentRecord.jsf` | PC | 缴费记录 | 302 → PC 登录 | 列表列与分页待抓 |
| 11 | `/selfservice/fee/preServiceList.jsf` | PC | 已申请服务 / 预置业务 | 302 → PC 登录 | 对应 4.4 |
| 12 | `/selfservice/trouble/troubleSubmit.jsf` | PC | 故障报修提交 | 302 → PC 登录 | **写操作**；表单字段与提交端点待抓 |
| 13 | `/selfservice/trouble/troubleList.jsf` | PC | 报修记录列表 | 302 → PC 登录 | 列表列待抓 |
| 14 | `/selfservice/faq/faqList.jsf` | PC | 常见问题（登录后） | 302 → PC 登录 | 公开 FAQ 另走 `/selfservice/preregister/unLoginFaqList.jsf` |
| 15 | `/selfservice/snac/macList.jsf` | PC | MAC 绑定列表 | 302 → PC 登录 | 与移动 #2 对应 |
| 16 | `/selfservice/boundIp/boundIpList.jsf` | PC | 静态 IP 绑定列表 | **200 空壳**（44080 B） | 会话过滤器放行但渲染匿名空壳，结构见 4.9 |
| 17 | `/selfservice/snac/byodMacBoundDetail.jsf` | PC | BYOD MAC 绑定详情 | 302 → PC 登录 | 单终端绑定详情 |

> 匿名壳页观察（#16）：顶栏显示「登录名：()」空括号、列表「未找到符合条件的记录，共有 0 条」；注销按钮 onclick 指向 `/Logout.jsf`（现有常量 `SELF_PC_LOGOUT_PATH=/selfservice/logout.xml`，**两处口径不一致，需登录态复核**）。模块导航均为 PrimeFaces ajax 按钮（`PrimeFaces.ab({source:'mainForm:<随机id>'})`），壳页内无静态 `.jsf` 超链接可提取路由映射。

## 3. 登录表单与提交 / Login Form & Submission

### 3.1 PC 版（`/selfservice/login.jsf`，表单 `mainForm`）

| 字段名 / Field name | 类型 / Type | 说明 / Notes |
|---|---|---|
| `detemineIsShow` | hidden（无 `mainForm` 前缀） | 当前中文登录图标识，默认 `login_zh.gif` |
| `mainForm:username` | text | 帐号名，必填 |
| `mainForm:password` | password | 密码，必填；**提交前**经前端函数 `imc_byod_function_base64_with_chinese(...)` 做可逆编码后再放入提交值 |
| `mainForm:code` | text | 验证码，`maxlength=4`，必填（隐藏项 `mainForm:ifCheckCode=true` 控制是否校验） |
| `mainForm:usertype_input` | select | 用户类型：`1` 普通用户（默认 selected）/ `2` 设备管理用户；切换时前端 `differWithType()` 显隐对应入口 |
| `mainForm:usertype_focus` | text（readonly） | PrimeFaces SelectOneMenu 只读焦点占位字段，提交为空 |
| `mainForm:loginCmd` | submit 按钮 | 触发登录动作的按钮标识，按钮无 value（显示文案在 `span.ui-button-text`），提交为空值字段 |
| `mainForm:ifFromGuestCenter` | hidden | 是否来自访客中心，默认 `0` |
| `mainForm:descContent` | hidden | 访客管理员描述文案，默认 `访客管理员管理访客` |
| `mainForm:ifCheckCode` | hidden | 是否校验验证码，默认 `true` |
| `mainForm_SUBMIT` / `javax.faces.ViewState` | hidden | JSF 提交标记与视图状态，**每次 POST 必须随表单回传**当前页的 ViewState |

- 表单 `action` 为 `/selfservice/login.jsf;jsessionid=<JSESSIONID>`，`enctype=application/x-www-form-urlencoded`。
- 验证码图片：`/selfservice/codeImages/checkCode<数字>.jpg`；「看不清，换一张」走 PrimeFaces ajax（`mainForm:switchValidCode`）异步刷新。
- 密码编码：函数体已从 `ssv.js`（`/selfservice/javax.faces.resource/jquery/ssv.js.jsf?ln=jscript`）取得并核对，分两步：① `imc_byod_function_base_escape` 逐字符 `escape()`，码位 >255 的中文把 `%uXXXX` 替换为字面 `\uXXXX`（大写十六进制、4 位补零），其余字符原样、反斜杠双写；② `imc_byod_function_bouncycastle_base64` 用标准字母表 `A–Z a–z 0–9 + /`、`=` 填充，按 `charCodeAt & 255` 取每字符低 8 位做 Base64。纯 ASCII 口令等价标准 Base64(UTF-8 字节)。**属前端可逆编码，不是服务端强加密**。客户端 `core/SelfServiceCodec.cpp` 已按此复刻。
- 页面另有 `mainForm:faqHidden` 被 JS 函数 `changeFaqHidden()` 引用，但静态表单中无对应 `<input>`，提交时不带该字段。
- 浏览器兼容提示：推荐 IE10/IE11、Firefox 30+（页脚 50+）、Chrome 44+。

### 3.2 触屏版（`/mselfservice/login.jsf`，ICEfaces 表单）

| 字段名 / Field name | 类型 / Type | 说明 / Notes |
|---|---|---|
| `textInput` | text | 帐号名，`maxlength=32` |
| `loginCodeInput` | password | 密码，`maxlength=32`，**前端明文提交**（不做 PC 端那种 Base64 编码） |
| `code` | text | 验证码，`maxlength=4` |
| `submitBtn` | submit 按钮 | 登录按钮，提交值为 `登录` |
| `j_id_h_SUBMIT` | hidden | ICEfaces 主表单提交标记，`1` |
| `ice.window` / `ice.view` / `javax.faces.ViewState` | hidden | ICEfaces + JSF 视图状态，POST 须回传 |

- 主表单 `id/name=j_id_h`，`action=/mselfservice/login.jsf;jsessionid=<JSESSIONID>`；页面另含两个 ICEfaces 内部表单，命名形如 `<随机前缀>-retrieve-update`、`<随机前缀>-single-submit`（前缀由 ICEfaces 每次渲染随机生成，如本轮 `vpp4m9ueskv-…`，**不可写死**），各带自身 `_SUBMIT=1` 与 ViewState。
- 验证码图片：`/mselfservice/Kaptcha.jpg?<随机数>`，点击/触摸刷新。
- 登录前前端校验：空帐号、空密码、空验证码分别弹提示框（`show_warning_panel`）。

### 3.3 找回密码 / Password Recovery

- 触屏版：帐号名 `textInput` + 验证码 `code`，提交按钮 `sendMail`（按帐号向预留邮箱/手机发送重置链路）。
- PC 设备用户：帐号名 `mainForm:accountName` + 验证码 `mainForm:code`。
- 具体发送渠道（邮件/短信）、重置链接有效期与后续步骤需登录/收信后复核。

## 4. 登录后功能模块（按页面文案梳理，字段名脱敏）/ Post-Login Modules

> 以下模块与字段名来自用户提供的已登录页面文案；**字段取值一律不落档**。页面真实 `.jsf` 路径、表单 `name` 与 AJAX 端点待登录态抓包确认。

### 4.1 基本信息 / Basic Profile

| 字段 / Field | 可编辑 / Editable |
|---|---|
| 用户姓名 | 是（更新资料页，必填标记 `*`） |
| 证件号码 | 是（必填标记 `*`） |
| 通讯地址 | 是 |
| 电话 | 是 |
| 电子邮件 | 是 |

### 4.2 用户接入信息 / Account & Access Info

| 字段 / Field | 说明 / Notes |
|---|---|
| 帐号名 | 登录帐号，只读 |
| 帐号状态 | 如「正常」等状态枚举 |
| 允许用户修改密码 | 是/否 |
| 启用密码控制策略 | 是/否 |
| 开户日期 | 日期 |
| 下次登录需修改密码 | 是/否 |
| 帐号类型 | 如「预付费」等计费类型 |
| 帐号余额（元） | 金额，敏感，运行时读取 |
| 帐号生效时间 | 日期时间，可空 |
| 帐号失效时间 | 日期时间 |
| 最大闲置时长（分钟） | 数值，可空 |
| 在线数量限制 | 并发在线上限 |
| 在线状态 | 在线/离线 |
| 当前在线数 | 数值 |
| 最后一次下线时间 | 日期时间 |
| 登录提示信息 | 文本，可空 |
| LDAP 服务器认证 | 是/否 |
| 创建者 | 可空 |

### 4.3 绑定信息 / Binding Info

| 字段 / Field | 说明 / Notes |
|---|---|
| 端口号 | 接入端口，可空 |
| 无线 SSID | 关联热点，可空 |
| 计算机名称 | 终端主机名，可空 |
| Windows 域 | 域信息，可空 |
| MAC 地址 | 绑定终端网卡；更新资料页中可编辑 |

### 4.4 已申请的服务信息 / Granted Services

列表字段：服务名、服务描述、服务后缀、计费周期开始时间、计费周期结束时间。
已观测到的服务后缀示例（属账号开通项，非个人敏感标识）：`gdeivpn`（VPN 接入）、`gdeiwifi-s`（学生 WIFI）、学生接入。

### 4.5 用户费用信息 / Fee Info

| 字段 / Field |
|---|
| 帐号名 |
| 帐号状态 |
| 帐号类型 |
| 帐号余额（元） |
| 应缴费用（元） |

### 4.6 上网明细查询 / Online History

页面文案提及「查询上网明细」，对应历史在线记录/流量明细列表；**查询条件、分页参数、时间范围与返回列待登录态抓包**。预期字段方向：上线时间、下线时间、在线时长、接入方式（有线/无线）、SSID/端口、MAC、上下行流量、在线状态等，以实际页面为准。

### 4.7 其他功能 / Other

- 更新用户资料：提交 4.1 可编辑项 + 绑定 MAC 地址。
- 网络故障报修：页面自述功能之一，报修表单字段与提交端点待抓包。
- 终端设备管理：绑定/解绑终端 MAC、查看在线设备。
- 修改密码：登录后自助改密入口（与 3.3 忘记密码流程不同），表单与策略校验待抓包。

### 4.8 在线终端与踢人（移动端 `/mselfservice/onlineuser/`）

> 字段名来自已登录页面截图；取值一律不落档。报文结构与提交端点未抓取，**踢人为写操作，调研阶段不得对当前在线设备触发**。

**在线终端列表 `onlineUserList.jsf`（截图 1）**

| 字段 / Field | 说明 / Notes |
|---|---|
| 在线终端计数 | 标题括号内在线台数 |
| 登录名 / 当前在线 IP | 列表顶部，属账号与网络标识，运行时读取并脱敏 |
| 终端类型 | 图标 + 文案（PC / 手机等） |
| 服务名 | 如「学生接入」 |
| MAC 地址 | 终端网卡 |
| 接入时间 | 上线时间 |
| 接入时长 | 在线时长 |

**终端详细信息（列表点入，踢人入口；截图 2）**

| 字段 / Field | 说明 / Notes |
|---|---|
| 帐号名 | 只读账号 |
| 登录名 | 登录标识 |
| 用户姓名 | 实名，敏感 |
| 服务名 | 接入服务 |
| 上线时间 | 本次上线时间 |
| 接入时长 | 在线时长 |
| 终端类型 | PC / 手机等 |
| 用户 IP 地址 | 在线 IP |
| 用户 MAC 地址 | 终端网卡 |
| 用户 SSID | 关联热点，可空 |
| 「清除在线信息」按钮 | **踢人/远程下线该终端**，写操作；报文经 ICEfaces/PrimeFaces AJAX 提交，字段名、source、ViewState 与成功判定待抓包 |

- 现有覆盖：`DevicePortalClient::parseOnline` 已从 `currentOnline` / `historyOnline` 取 `deviceType / mac / ip / duration / service / startTime / endTime`。
- 缺口：客户端设备详情骨架 `DeviceDetailPage.qml` 已落地（条目点击进入，未产出字段留占位），但门户侧的**用户姓名、帐号名、SSID** 等字段未建模；列表与详情是否同一 DOM 还是二次跳转、踢人按钮的 AJAX 报文均待登录态抓包。
- 名额管理关联：并发上限内满员时，可对不保活/非本机终端执行踢人；但门户不暴露对端是否安装本客户端、是否保活，名额释放决策需产品规则另行定义（见任务 #85）。

### 4.9 静态 IP 绑定（PC `/selfservice/boundIp/boundIpList.jsf`）

> 该页匿名可访问但渲染空壳（4.9 结构取自 2026-11-24 匿名 200 响应；数据行需登录后填充）。

| 项 / Item | 结论 / Finding |
|---|---|
| 列表表头 | IP 地址、MAC 地址、安全组、绑定时间、修改 |
| 操作按钮 | 删除（`mainForm:delete`）、申请静态 IP 地址、行内修改 |
| 行选择 | `mainForm:data_selection`（PrimeFaces 行选中）；删除前 `checkTableSelected('mainForm:data', '请至少选择一条记录。')` 校验 |
| 列表组件 | `mainForm:data`，支持分页（8/15/50/100/200）与排序，均为 PrimeFaces partial submit |
| 匿名空态 | 「未找到符合条件的记录。共有 0 条记录，当前第 0 - 0，第 1/1 页。」 |
| 写操作 | 解绑 IP、申请静态 IP、修改绑定均走 PrimeFaces ajax（`PrimeFaces.ab({source:'mainForm:…'})`），具体 source、请求参数与响应待登录态抓包 |

## 5. 对接要点 / Integration Notes

1. **会话保持**：JSF/ICEfaces 为有状态服务，POST 必须携带 `JSESSIONID` Cookie 与当前页 `javax.faces.ViewState`（触屏端另需 `ice.window`/`ice.view`）；ViewState 与会话绑定，刷新页面后须重新取页。
2. **提交方式**：列表查询、按钮操作多经 PrimeFaces ajax 或 ICEfaces 增量提交，字段 `name` 带 `mainForm:` 前缀；不能按普通 REST 表单臆造端点，需以登录后实际请求为准。
3. **密码编码**：PC 端提交前对密码做前端可逆编码；客户端若自行登录，需先在浏览器里确认 `imc_byod_function_base64_with_chinese` 的完整实现（UTF-8 处理 + Base64 字母表），不要直接发送明文，也不要误用标准 Base64 导致校验失败。
4. **验证码**：登录与找回密码均带 4 位图形验证码，存在会话绑定；自动化对接需处理验证码识别或改为引导用户在浏览器/系统密钥库侧完成登录。
5. **敏感数据最小化**：余额、证件号、电话、邮箱、MAC、明细记录仅在用户本人登录后的界面/本地缓存中使用；日志、崩溃上报、仓库文案一律脱敏。

## 6. 与现有客户端的关系 / Relation to the Client

- 本自助平台面向**已入网后的账户管理**（资料、费用、绑定、明细、报修），与仓库现有「校园网认证上线/保活」链路（captive portal 拨号登录）属于不同环节：前者是 NAC 自助 Web 台，后者是接入认证。
- 客户端可在后续版本中以「账户中心」入口对接：登录态复用或独立跳转，先只读展示基本信息/余额/在线状态，再视需要开放改资料、改密、绑定 MAC 等写操作。
- **2026-11-23 后端进展**：PC 账户客户端 `AccountPortalClient` 与口令编码 `SelfServiceCodec` 已纳入 CMake 构建，并经 `AccountController` 装配到应用层（QML 属性 `app.account`）；captive 下线（`sessionCleared`）时联动清理门户会话。登录后 `main.jsf` 的资料 / 余额 / 费用 / 明细解析（`parseProfile`）与对应 QML 展示仍待登录样本，当前为空占位，不臆造选择器。

## 7. 登录后待补抓清单 / Post-Login TODO

- [ ] PC 登录后首页（代码暂用 `/selfservice/main/main.jsf`）左侧/顶部菜单的真实 `.jsf` 路径与页面标题映射；重点核对 PC `/selfservice/fee/`、`/selfservice/guest/` 下实际文件名。移动端 `/mselfservice/user/index.jsf` 已接入只读在线/历史列表，其子页与菜单路径仍需登录态复核。2026-11-24 用户提供的 17 个登录后路径见 2.2 表，待登录态逐页核对真实存在性与 DOM。
- [ ] 各模块列表与详情的 AJAX 端点、请求参数、分页/时间范围参数与返回 JSON 结构。
- [ ] 上网明细查询的条件项、返回列与流量单位。
- [ ] 修改密码、更新资料、报修、绑定/解绑 MAC 的提交字段名、校验规则与成功/失败响应。
- [ ] 在线终端「清除在线信息」踢人按钮的 AJAX 报文（source、参数、ViewState、成功/失败判定），见 4.8；**调研阶段禁止对当前在线设备触发**。
- [ ] 静态 IP 绑定列表（4.9）登录后数据行 DOM，以及解绑 / 申请静态 IP / 修改绑定的 PrimeFaces partial submit 报文。
- [ ] PC 注销路径复核：匿名壳页注销 onclick 指向 `/Logout.jsf`，现有常量 `SELF_PC_LOGOUT_PATH=/selfservice/logout.xml`，两处口径需登录态统一。
- [ ] 在线终端详情的用户姓名 / 帐号名 / SSID 字段选择器，补进设备模型（现有 `parseOnline` 未取这三项）。
- [x] `imc_byod_function_base64_with_chinese` 完整函数体已从 `ssv.js` 取得并核对（见 3.1），`core/SelfServiceCodec.cpp` 已复刻。
- [ ] 验证码生成/校验会话绑定方式，以及连续失败锁定策略。
- [ ] 设备管理用户（`usertype=2`）与访客自助（`mlogin.jsf`）的专属功能与字段。

### 7.1 匿名可达性实测（2026-11-22，校园网直连、未登录会话）

> 环境：本机已由路由器 NAT 改为校园网直连（Ethernet 取得 `10.0.146.65`，NCSI 200、外网已通）；下列请求仍为**匿名无会话**探测。DNS `nac.gdei.edu.cn → 210.38.64.39`。

| 路径 | 上下文 | 匿名结果 |
|---|---|---|
| `/` | 8080 根 | `200`，126 B，页面内 JS `window.location.href='/selfservice/index.xhtml'` |
| `/selfservice/login.jsf` | PC | `200`，17005 B，下发 `JSESSIONID` + `oam.Flash.RENDERMAP.TOKEN`，`Path=/selfservice` |
| `/mselfservice/login.jsf` | 移动 | `200`，14722 B，下发 `JSESSIONID` + TOKEN，`Path=/mselfservice` |
| `/selfservice/index.xhtml` | PC | `200`，691 B，`meta refresh 0;URL=login.jsf` 跳登录 |
| `/selfservice/index.jsf` | PC | `200`，687 B，`meta refresh 0;URL=login.jsf` 跳登录 |
| `/selfservice/main/main.jsf` | PC | `404`（受会话保护，未登录不返回页面） |
| `/mselfservice/user/index.jsf` | 移动 | `302` 跳移动登录 |
| `/mselfservice/snac/macList.xhtml` | 移动 | `302` 跳移动登录 |
| `/portal?nasip=192.168.100.8` | 8080 captive 入口 | `302 → /portal/?nasip=192.168.100.8`；已在线会话再访问返回 `200` 空体 |

> 结论：无登录会话时拿不到任何登录后页面 DOM；`AccountPortalClient::parseProfile` 的资料/服务解析规则必须在取得 `main.jsf` 已登录样本后再实现，当前为空占位。

> 采集方式三选一：① 用户在已登录浏览器 F12 复制各接口请求/响应 JSON 回贴；② 本机接入 gdei-wifi 或登录 WebVPN 后继续抓取；③ 先按第 4 节字段名搭个人信息模型与 UI 骨架，接口留待对接。
