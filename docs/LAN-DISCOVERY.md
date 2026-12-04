# 内网设备发现 / LAN Discovery

- 模块路径：`src/net/LanDiscovery.*`、`src/app/LanDiscoveryController.*`、`src/net/{OuiDatabase, ServiceProbe, SsdpProbe, NetbiosName, NeighborCache, DnsCodec}.*`、`src/core/LanAssetStore.*`、`src/app/DeviceMergeController.*`、`qml/pages/LanDiscoveryPage.qml`
- 协议版本：心跳自报 `v=2`（`v=1` 仍可解析）
- 落地日期：2026-11-26（CST, UTC+8）
- 适用端：Windows / macOS / Linux / Android（各端可用通道见第 13 节）

## 1. 定位与边界

发现模块只做三件事：**谁在这个二层网段里、它是谁、我能连它做什么**。它是整个 P2P 协作的前置层，不承载任何传输。

必须遵守的边界（对应项目规则第 4、5 节）：

| 边界 | 实现方式 |
| ---- | ---- |
| VPN 网段彻底隔离 | 隧道网卡名（tailscale / wireguard / openvpn / zerotier / vpn / tun / tap / ppp）在取本机地址、取邻居表、发 SSDP、发心跳时全部跳过；来源 IP 还必须落在本机非隧道网段（`inLocalSubnet()`）内才被接受 |
| 不做全网扫描、不引发 ARP 风暴 | 只读本机邻居表 + 组播/广播提问；不主动逐 IP 扫段；端口探测只针对**已发现**主机，且固定 13 个端口、一台一台排队 |
| 不自建用户库、不缓存花名册 | 内存态 `QHash` 保存当前在线设备；跨重启记忆只有 `LanAssetStore`（按 MAC 的本地台账，QSettings，无服务端） |
| 仅校内二层 LAN 启用 | 所有通道都限定在非隧道、非环回的本机网段；公网地址一律忽略 |
| 风险与能力差异 UI 显性告知 | 「非可信」橙色徽标 + 顶部警示条 + 全部/可信/非可信过滤 |

## 2. 模块与调用关系

```
main.cpp
 ├─ ConfigStore            → 昵称 discoverNickname、自动开始 discoverAutoStart、学号/口令（仅用于算指纹）
 ├─ LanDiscoveryController → QML 门面 app.lanDiscovery
 │    └─ LanDiscovery（引擎）
 │         ├─ DnsCodec          报文编解码（UDP53 通道 & mDNS）
 │         ├─ NeighborCache     Windows GetIpNetTable / Linux /proc/net/arp、默认网关
 │         ├─ NetbiosName       NBSTAT 查询与全名称表解析
 │         ├─ OuiDatabase       MAC 前缀 → 厂商（内置约 200 条 + 本地管理位判定）
 │         ├─ ServiceProbe      13 端口 TCP + HTTP/TLS/SSH 特征
 │         └─ SsdpProbe         M-SEARCH + UPnP 描述 XML
 ├─ LanAssetStore          → 按 MAC 的本地台账（240 条上限）
 └─ DeviceMergeController  → 门户设备 × 内网发现 × 本地台账 三源合并，供「设备」页
```

`main.cpp` 里的装配要点：

- `lanDiscovery.setNickname(config.discoverNickname())`，配置变更即时同步；
- 学号与口令变化时调用 `setAccount(user, pass)` / `clearAccount()`，只算指纹、不保存口令（口令本身仍由 `ConfigStore` 的平台安全存储管理）；
- `discoverAutoStart`（默认 `true`）且 `auth.online() || session.loggedIn() || casClient.authenticated()` 时自动 `start()`；统一身份认证成功即视为已登录，不再等 captive 在线态刷新。

## 3. 设备档案字段（`LanDevice`）

一次发现的结果就是这条结构，QML 详情页直接逐项渲染。

| 字段 | 含义 | 来源 |
| ---- | ---- | ---- |
| `ip` / `address` | IPv4 地址 | 所有通道 |
| `mac` | 单播 MAC（ARP 只给「出网那张网卡」） | 邻居表 / NBSTAT / 对端自报 |
| `deviceId` | 32 位 hex 设备 ID（`SHA256(machineUniqueId + "::gdei-device")` 前 32 位） | 仅本 App 节点 |
| `nickname` / `hostname` / `classId` / `model` | 昵称、主机名、班级 ID、平台名 | 仅本 App 节点 |
| `displayName` / `namePriority` | 展示名与其来源可信度，见第 4 节 | 多源竞争 |
| `services` | mDNS 服务类型、`_gdei._udp` 等 | mDNS |
| `sources` | 来源链：`arp` / `mdns` / `heartbeat` / `portal53` / `nbns` / `ptr` / `ssdp` / `ports` / `gateway` | 累计 |
| `vendor` | OUI 厂商；本地管理位 MAC 记为「虚拟/随机 MAC」 | OUI 表 |
| `workgroup` / `nbNames` | NetBIOS 工作组/域、全名称表 | NBSTAT |
| `openServices` | `service:port` 列表 | 端口探测 |
| `httpServer` / `httpTitle` / `tlsCn` | HTTP `Server` 头、页面 `<title>`、TLS 证书 CN | 端口探测 |
| `sshBanner` | SSH/FTP/Telnet 首行横幅 | 端口探测 |
| `ssdpServer` / `ssdpLocation` / `ssdpModel` / `ssdpManufacturer` | UPnP 自报 | SSDP |
| `osGuess` | 推断系统 | 规则推理 |
| `peerOs` / `peerArch` / `appVersion` / `peerMacs` / `peerIfaces` / `peerUptimeSec` / `capabilities` | 对端自报全量信息 | 心跳 v2 |
| `trusted` / `accountOwned` | 可信节点、是否同账号 | 自报 |
| `isGateway` / `profiled` | 是否本机默认网关、是否已完成一次端口探测 | 网关表 / 探测 |
| `firstSeen` / `lastSeen` / `online` | 时间戳与在线态 | 引擎维护 |

## 4. 四条通道与命名优先级

| 通道 | 机制 | 何时可用 |
| ---- | ---- | ---- |
| A. mDNS | 5353 组播，收所有 PTR/SRV/TXT/A；自身应答 `_gdei._udp.local`（instance=昵称或主机名，host=`gdei-<id前8位>.local`） | 认证前后均可（同网段二层可见即通） |
| B. 自研心跳 | UDP 47820 广播（`255.255.255.255` + 每网卡定向广播），30s 一轮，携带完整身份与 v2 档案 | 认证后 |
| C. Portal 前通道 | UDP 53，发送「DNS 形状包」`p.<id前6>.<seq>.gdei.local` 的 TXT 查询（QU 置位），对端以 QR/AA 单播 TXT 分片应答；不做 DNS 隧道 | 认证前也能通（学校只放行 53） |
| D. 邻居表 + PTR | Windows `GetIpNetTable`、Linux `/proc/net/arp`；可选反向 DNS PTR（默认关闭） | 认证后 |

命名优先级（数值越大越可信，只有更高优先级才能覆盖已有名字）：

| 优先级 | 来源 | 说明 |
| ---- | ---- | ---- |
| 100 | 心跳 / mDNS `_gdei` / UDP53 | 本 App 节点自报，最可信 |
| 90 | mDNS 主机名 | 别的设备自报的真实主机名 |
| 80 | SSDP `friendlyName` | 通过「像不像设备类型」过滤后才采信 |
| 70 | NetBIOS 计算机名 | Windows / Samba |
| 40 | 反向 DNS PTR | 默认关闭 |
| 10 | 仅 ARP | 只有 IP/MAC，`hasName()==false` → 显示「未知」 |

**「未知」是明确结论，不是占位**：只有 MAC 与 IP 时一律显示「未知」，绝不从 OUI、UPnP、端口猜一个名字糊上去。

## 5. 心跳与身份报文（v2）

`identityBlob()` 生成，`;` 分隔、`key=value`、仅剔除字段内的 `;` 与 `=`。广播/单播、mDNS TXT、UDP53 三处共用同一份报文（TXT 按 200 字符切片以适配 255 字节上限）。

| 键 | 含义 | 示例 |
| ---- | ---- | ---- |
| `d` | 固定 `gdei.disc`，用于过滤非本协议报文 | `d=gdei.disc` |
| `v` | 协议版本，当前 `2` | `v=2` |
| `id` | 设备 ID（32 hex） | `0123456789abcdef0123456789abcdef` |
| `h` | 主机名 | `DESKTOP-ABC` |
| `n` | 昵称 | `小白` |
| `c` | 班级 ID（仅本地比对，不落库） | `class-2025-1` |
| `m` | 平台（`QSysInfo::productType()`） | `windows` |
| `p` | 本机服务端口（后续 P2P 用） | `47820` |
| `o` | 系统全名 | `Windows 11 Pro 23H2` |
| `ar` | CPU 架构 | `x86_64` |
| `av` | 客户端版本 | `1.2.3` |
| `mac` | 主网卡 MAC | `aa:bb:cc:dd:ee:ff` |
| `ifc` | 网卡清单，`名\|IP\|MAC\|wifi/ether`，逗号分隔（最多 4 条） | `以太网\|192.168.0.55\|aa:bb:cc:dd:ee:ff\|ether,WLAN\|192.168.0.56\|11:22:33:44:55:66\|wifi` |
| `up` | 运行秒数（自 `start()` 起算） | `3725` |
| `cap` | 能力标记，见下 | `disc,mdns,portal53` |

示例（单行、实际不带换行）：

```
d=gdei.disc;v=2;id=0123456789abcdef0123456789abcdef;h=DESKTOP-ABC;n=小白;c=class-2025-1;m=windows;p=47820;o=Windows 11 Pro 23H2;ar=x86_64;av=1.2.3;mac=aa:bb:cc:dd:ee:ff;ifc=以太网|192.168.0.55|aa:bb:cc:dd:ee:ff|ether, WLAN|192.168.0.56|11:22:33:44:55:66|wifi;up=3725;cap=disc,mdns,portal53
```

- **能力标记** `cap`：`disc`（发现）、`mdns`、`portal53`（认证前通道可用）、`probe`（允许对端做端口探测）。留作后续文件传输的准入判断，目前只用于展示。
- **向后兼容**：解析按 key 逐个赋值，缺失的键保持默认值；`v=1` 老节点照样能被识别为可信，只是没有 `o/ar/av/mac/ifc/up/cap` 这些字段。
- **MAC 补全**：ARP 只能看到对端「出网那张网卡」的 MAC，`ifc`/`mac` 让对端把所有网卡的 MAC 一起报上来；若本机 ARP 没拿到 MAC，会用自报值补齐。
- **不落库**：这些字段只在内存里展示，不写磁盘（台账只记名字/厂商/系统这类摘要，见第 9 节）。

## 6. 可信 / 非可信 / 同账号

| 状态 | 判定 | UI |
| ---- | ---- | ---- |
| `trusted=true` | 心跳、mDNS `_gdei` TXT、UDP53 TXT 任一通道收到**本客户端自报身份** | 正常条目，可进 P2P |
| `trusted=false`（非可信节点） | 只有 ARP / mDNS 普通服务 / NetBIOS / PTR / SSDP / 端口探测 | 橙色「非可信」徽标 + 顶部警示条，过滤可分「可信 / 非可信」 |
| `accountOwned=true` | 对端自报的账号指纹与本机一致 | 「我的设备」标记，用于区分自家多台设备 |

**账号指纹**：`HMAC-SHA256(key=学号, message=口令)` 前 16 位十六进制。双方自己的设备都能算出同一个指纹，陌生人没有口令算不出来，也无法反查学号。它**未经门户签名**，只是「自述」，因此不参与任何权限判定，只做分组标签。

后续 P2P 传输的门禁已预留：`LanDiscoveryController::isTrusted(ip)`，非可信节点不进入传输流程。

## 7. 主动档案增强

> 全部只针对**已发现**的主机，参数固定且很小；不做全端口扫描、不做网段扫描。

**端口探测（`ServiceProbe`）**

- 固定端口表：`80, 443, 445, 139, 22, 3389, 8080, 8443, 21, 23, 53, 5900, 9100`
- 每台主机并发连接全部端口，单台总预算 **1600ms**；引擎**一台一台排队**，单机冷却 5 分钟（`serviceProbeIntervalMs`）
- Web 端口（80/8080/5000/8000/8081）：`GET /` 取状态行、`Server` 头、页面 `<title>`（用 GET 而非 HEAD——不少嵌入式面板对 HEAD 直接断开）
- TLS 端口（443/8443）：忽略证书校验，握手完成后取证书 CN 与组织名（只作信息展示，**不作设备名**——自签证书常写 `localhost` 或裸 IP，拿来当名字比「未知」更误导）
- SSH/FTP/Telnet（22/21/23）：服务端先说，仅读取首行横幅（如 `SSH-2.0-dropbear`）

### 7.1 服务端点目录（待落地，对标 Tailscale Endpoints 视图，不做扫段）

- **概念澄清**：Tailscale 那个 Endpoints 页列的是**本机正在监听的服务**，不是对整个 tailnet 逐段扫描；对端设备靠 100.x 直连地址访问。本项目不复制「全网扫端口」，只把**同 App 节点**上固定小端口表的探测结果整理成可点进的服务列表。
- **目录对象分三层（门禁从紧）**：
  1. **本机（self）**：本地枚举非隧道网卡上的监听端口（读 netstat / ss，无网络探测），对应 Tailscale 本机 Endpoints 那半视图；
  2. **同 App 可信节点（`trusted=true`）**：再按三级权限决定可见与可打开范围——
     - 本人账号设备（`accountOwned=true`）：全量端点可见、可唤起；
     - 同班节点：仅按班级权限放开的服务进目录，未放开的不列；
     - 全校内网可见节点：条目可展示，点开前必须弹风险确认；
     - 权限比对纯本地点对点完成，不存班级数据、不缓存花名册；
  3. **非可信节点**（ARP / NetBIOS / SSDP / 端口特征识别、未跑本客户端）：**不进端点目录、不生成可打开的协议链接**；只保留中立识别信息（厂商、系统推断等），不展示服务卡片。
- **准入边界（沿用现有规则）**：
  - 即使是可信节点，探测对象也仅限发现列表内主机；手动 IP 一次只加一个目标；不输入网段范围、不做 `/24` 扫段；
  - 端口表固定且很小，不做 65535 全端口扫描；
  - 隧道网卡（Tailscale `100.x` / WireGuard / VPN / tun / tap）上的地址与服务一律不列、不探；
  - 一台一台排队、单机 1600ms 预算、5 分钟冷却，配额不变。
- **端点条目模型**：`service`（ssh / smb / http / https / rdp / vnc / ftp …）、`port`、协议 `scheme`、横幅 / 页面标题、可信与权限层级；点击后由系统协议处理器打开（`ssh://user@ip:port`、`smb://ip`、`http://ip:port`、`rdp://`、`vnc://`）。客户端本身**不代理**这些第三方服务，也不保存对端服务口令。
- **端口表建议补充**：`5244`（AList / OpenList 类 Web 文件）、`47821`（本客户端传输端口，心跳 `cap` 已预留）、`3000 / 8000 / 8888` 常见 Web 面板；总数控制在约 18 个以内。
- **代码现状缺口（落地时修）**：`queueProfiles()` 目前只跳过 `self`，对非可信主机也会发 TCP 端口探测；需加可信门禁——端点目录与主动端口探测收敛到 self / 可信节点，非可信节点仅靠 ARP / NBNS / SSDP 被动应答补识别，不再逐端口主动连接。
- **跨层限制**：直连不可达的对端服务，不提供隧道 / 转发兜底（见 [`P2P-TRANSFER-PLAN.md`](P2P-TRANSFER-PLAN.md) 4.2 与 P2 清单）。

**SSDP / UPnP（`SsdpProbe`）**

- `M-SEARCH` 到 `239.255.255.250:1900`（`ST: ssdp:all`），**逐网卡**发送（多网卡机器单次发送只走默认路由，容易漏），每轮重发 3 次，收集窗口 3s，60s 一轮
- 解析 `SERVER` / `LOCATION` / `ST` / `USN`；对 `LOCATION` 只在明文 `http` 下 GET（2.5s 超时、48KB 上限），抽取 `friendlyName` / `modelName` / `manufacturer` / `modelNumber`
- `friendlyName` 先过「设备类型串」过滤（含 `device` / `igd` / `internet gateway` / `mediaserver` / `wan` / `lan` 等一律丢弃），避免 `WANConnectionDevice` 冒充设备名
- UPnP 的 `manufacturer` 常是 `MiniUPnP` 这类软件名，只进 `ssdpManufacturer` 字段，**不填 `vendor`**

**NetBIOS（`NetbiosName` + `parseNbstatFull`）**

- 只对已知 IP 单播 NBSTAT，每台每轮 ≤2 次、60s 一轮
- 从名称表直接取计算机名、工作组/域、网卡 MAC
- 这是 Windows/Samba 的协议：Linux 未装 Samba、Android 基本不应答，查不到属正常，绝不用它推断「一定是 Windows」

**OUI（`OuiDatabase`）**

- 内置约 200 条常见厂商前缀（Apple / Samsung / Huawei / Xiaomi / Intel / Realtek / Broadcom / Ubiquiti / MikroTik / TP-Link / D-Link / Netgear / ASUS / Cisco / Dell / HP / Lenovo / VMware / VirtualBox / QEMU / Hyper-V / Xen / Raspberry Pi / Espressif / Google / Amazon / Sonos / Roku / Sony / LG / Synology / QNAP / WD / 海康 / 大华 / Brother / Epson / Microsoft / ZTE 等）
- 第一字节 `0x02` 位置位即本地管理 MAC → 标记「虚拟/随机 MAC」，不再查表（避免把手机随机 MAC 猜成某厂商）

**网关与系统推断**

- 默认网关：Windows 遍历 `GetIpForwardTable` 取 `dest/mask = 0.0.0.0` 且度量值最小的一条；Linux 解析 `/proc/net/route`。命中即 `isGateway=true`
- OS 推断顺序（按识别力从强到弱）：SSH 横幅（Ubuntu/Debian/OpenWrt/Dropbear/Cisco）→ SSDP/HTTP 自报串（Windows / macOS / OpenWrt / Linux / Synology / QNAP）→ 端口特征（`rdp:3389` → Windows；`ssh:22` → Linux/Unix；`dns:53 + smb:445` → Linux (Samba/NAS)；`printer:9100`/`vnc:5900` → 嵌入式设备；仅 `smb:445` → Windows/SMB）

## 8. 生命周期与配额

| 参数 | 默认 | 含义 |
| ---- | ---- | ---- |
| 心跳 | 30s | `heartbeatIntervalMs` |
| mDNS 复查 | 45s | 定时重新提问 |
| 邻居表刷新 | 15s | ARP / 邻居缓存 |
| 状态清扫 | 10s | 标记离线、剔除过期 |
| 端口探测 | 单机冷却 5 分钟 | `serviceProbeIntervalMs` |
| SSDP | 60s | `ssdpIntervalMs` |
| 离线判定 | 90s | `deviceTimeoutMs`，`lastSeen` 超过即标离线 |
| 移除 | 3 × 90s | 连续 3 次超时（270s）才真正删除；仅 ARP 条目不做超时剔除 |
| 名单上限 | 500 台 | 超出按最旧淘汰 |

UI 变更做了 120ms 合并（`flushTimer`），一次组播答复不会引发列表连环重建。

## 9. 本地台账（`LanAssetStore`）

- 键：归一化 MAC（小写、去分隔符）；值：最后一次 IP、最佳显示名、主机名、厂商、对端系统、是否同账号、首末次时间
- 存储：`QSettings`，纯本地，无服务端、无数据库；上限 240 条，超出按最早未见淘汰
- 作用：设备这次不在线、或 ARP 没拿到时，仍能补出「这台是谁」；可疑的「名字凭空出现」在这里能被追溯

## 9.1 身份主键与 DHCP 换 IP 后的重识别 / Identity key & IP churn

> 2026-11-27 代码核对结论 + 待落地设计；当前代码尚未实现本节的合并与索引。

### 现状

- 在线表 `m_devices` 以 **IP 为键**（`deviceFor(addr)` 只按源地址查）；`applyIdentity` 把身份折进当前 IP 条目，**没有按 `deviceId` 的别名索引**。
- 三源合并（`DeviceMergeController`）先按 MAC、再按 IP 匹配；台账 `LanAssetStore` 以归一化 MAC 为键。
- 本机网卡 / IP 在每轮心跳（30s）轮询 `refreshLocalInterfaces()`，无即时接口变更钩子；本机换 IP 后要等下一轮才重新广播。

### 问题场景

对端 DHCP 续租 / 重连后拿到新 IP：旧 IP 条目走 90s 离线 → 270s 移除，新 IP 作为全新条目出现。虽然下一次心跳自报会重新带上 `deviceId / accountTag / 昵称` 并恢复 `trusted / accountOwned`，但存在四个缺口：

1. 旧 IP 条目残留为离线重复项，不立即清理；
2. `firstSeen`、历史摘要、台账关联不迁移到新条目；
3. 广播被隔离（A 类）时，新 IP 的身份只能靠查询通道慢慢到达；
4. MAC 随机化或换网卡后，MAC 键也对不上台账。

### 稳定身份层级（设计建议，开工前复核）

| 优先级 | 键 | 说明 |
| ---- | ---- | ---- |
| 1 | `deviceId` | 本 App 节点主键（`SHA256(machineUniqueId + "::gdei-device")`）；重装 / 清数据可能轮换，兜底靠账号分组 |
| 2 | `accountTag` | 同账号设备分组的二级键，自述指纹，不进权限判定 |
| 3 | MAC | 硬件线索，仅兜底，**不作唯一键**（手机随机 MAC、虚拟 / 临时网卡） |
| 4 | IP | 易变传输地址，永远不是身份 |

### 落地要点（发现层补强，不做整段扫描）

- 在线表保留 IP→条目供收发报文，另建 `deviceId → 条目` 索引；`applyIdentity` 发现已知 `deviceId` 来自新 IP 时：把档案迁到新 IP（保留 `firstSeen` / 历史 / `accountOwned` / 台账关联），旧 IP 条目立即标记陈旧下线，不等 270s，并更新索引。
- **防串号**：旧 IP 现由另一 `deviceId` 占用时，按全新未知条目处理，不继承原档案与信任状态。
- 台账增加 `deviceId / accountTag` 别名存储，MAC 降级为线索字段。
- **定向重解析**（已知可信 / 自有设备掉线后，禁止 `/24` 扫段）：
  1. 向最后已知 IP 发一次定向心跳查询，身份不符即丢弃；
  2. mDNS 重问 `_gdei._udp.local` / `gdei-<id前8位>.local`；
  3. Portal-53 通道按 id 前缀查询；
  4. 刷新邻居 / ARP 表，用台账最后 IP / MAC 作线索。
  手动 IP 直连仍是最后兜底（见第 13 节）。
- 本机侧：检测到本机接口 / IP 变化后，立即在全部通道重播身份，清理陈旧本地绑定，缩短对端 relearn 时间。

### 租约实测（2026-11-27 宿舍）

本机 DHCP 租约 2094 年到期、服务器 `192.168.0.3` 租约约 68 年，宿舍路由器基本是长租约 / 地址绑定；校园 WiFi、宿舍端口可能使用短租约并在断线后回收地址，因此设计上仍按「IP 易变」对待，不能假设地址固定。

## 10. 三源合并（`DeviceMergeController`）

「设备」页不再直接展示门户返回的一串裸 MAC，而是三路合并：

| 来源 | 提供 |
| ---- | ---- |
| 门户设备列表（`DeviceController`） | MAC / IP / 在线时长（服务器视角，权威在线态） |
| 内网发现（`LanDiscoveryController`） | 名字、厂商、系统、同账号标记 |
| 本地台账（`LanAssetStore`） | 历史名字（设备此刻不在线时兜底） |

对外三个计数：`matchedCount`（局域网已核实，对端跑本客户端并自报身份）、`historyCount`（名字来自台账）、`onlineCount`。

## 11. 发现页 UI（`qml/pages/LanDiscoveryPage.qml`）

路由：主栈索引 **11**（子页，父 Tab=「发现」2）；入口在发现页 `NavEntryRow`「内网发现」。

- 状态卡：运行开关、Portal 前通道状态（`portalChannelActive` / `portalChannelError`，绑定 53 失败会提示需要管理员权限）、本机地址、昵称输入与保存
- 非可信提示条：有非可信节点时常驻显示，说明「它们不是本客户端节点」
- 列表卡：统计 `总 / 可信 / 非可信`，三档过滤；行内 `名称 → IP · MAC · 厂商 → 开放服务`；`self` / `trusted` / `untrusted` / `accountOwned` 徽标
- 详情卡：按 IP 记住选中项，31 行 `KeyValueRow` 逐项展示（厂商、系统推断、对端系统、架构、客户端版本、是否网关、MAC、对端 MAC、主机名、昵称、工作组、NetBIOS 名称表、对端网卡、开放服务、mDNS 服务、Web 头、页面标题、证书 CN、SSH 横幅、UPnP 型号/厂商/头/描述地址、设备 ID、班级 ID、能力标记、运行时长、来源、首次发现、最后在线、信任状态）
- 空值统一显示「—」，非本 App 节点不会因为没数据而显示一屏空白

## 12. 实测记录（2026-11-26，本机 192.168.0.100，家庭网段 192.168.0.0/24）

| IP | 名称 | 厂商 | 系统推断 | 端口 | 关键证据 |
| ---- | ---- | ---- | ---- | ---- | ---- |
| 192.168.0.1 | 未知 | — | 嵌入式设备 | 80 / 443 | `GoAhead-http`、UPnP `MiniUPnPd 1.0`、网关 |
| 192.168.0.10 | `openwrt-gxnas` | Synology | 嵌入式 Linux | 80 / 443 / 22 / 445 / 53 | `SSH-2.0-dropbear`、mDNS `_smb._tcp` `_ssh._tcp` |
| 192.168.0.147 | 未知 | — | Linux | 80 / 443 / 53 | 页面标题「中兴智能路由器」、UPnP `ZXHN E2633 V1.0` / ZTE |
| 192.168.0.193 | 未知 | — | Windows | 3389 / 445 | 仅 RDP+SMB，NetBIOS 与 mDNS 均未应答 |

- 4 台全部 `trusted=0`（没有一台跑本客户端）；`portal53=1`（认证前通道可用）
- 对端自报链路用「伪造第二节点心跳打回环」验证过：`trusted=1`、`deviceId/nickname/host/classId/model/peerOs/arch/app/up/peerMacs/peerIfaces/caps` 全部正确解析，多网卡 MAC 成功合并，`up=3725` 显示为 `1h 2m`
- 修掉的真问题：ARP `dwAddr` 字节序（IP 曾显示成 `1.0.168.192`）、Tailscale `100.x` 网卡混入发现、本地管理位判错（`e4:4e:12` 曾被误标「虚拟/随机 MAC」）、TLS CN 曾冒充设备名、UPnP `manufacturer` 曾冒充厂商

## 13. 已知限制与未落地项

| 项 | 现状 / 原因 |
| ---- | ---- |
| Android 绑定 53 | 非 root 无法 bind 特权端口；认证前通道在 Android 上不可用，认证后可正常发现 |
| Linux / macOS 绑定 53 | 需 root 或 `setcap cap_net_bind_service`；拿不到会自动降级为「仅认证后可发现」 |
| macOS 邻居表 | `NeighborCache` 在 Apple 平台返回空，靠 mDNS / NetBIOS 补名字 |
| Windows 机器的 NetBIOS | Windows 11 默认关「网络发现」或防火墙拦 137 时无应答；对端配置问题，客户端无法强制 |
| UPnP 描述取不到 | 部分面板返回 302 / 需 Cookie，目前只拿 `SERVER` 头；跟随重定向需再评估是否越过「轻量探测」的边界 |
| `setAccount` 与 QML | 控制器 API 与 `main.cpp` 装配已完成，发现页尚未提供输入框（指纹由登录态自动计算） |
| 端口探测 / SSDP 默认开关 | 目前默认开启（对已发现主机、5 分钟冷却）。是否改为「默认关闭 + 手动深度探测」尚未拍板 |
| 手动 IP 直连 | 项目规则里的兜底手段，代码尚未实现（当前只覆盖同二层网段，跨子网看不到） |
| 换 IP 身份合并 | 在线表按 IP 建键、无 `deviceId` 索引；同一设备换 IP 后旧条目残留、档案与台账关联不迁移（设计见 9.1，未落地） |

## 14. 安全与合规

- 心跳与自报字段是**局域网明文广播**：同一二层网段内任何抓包者都能看到网卡列表与 MAC。若后续开放到「全校可见」，建议增加「自报粒度」档位（仅昵称 / 报系统 / 报全量），并默认只对同班放开全量。
- 端口探测与 SSDP 属**主动探测**，但只对已发现主机、端口表固定且很小、一台一台排队，不构成全网扫描，也不引发 ARP 风暴。
- 可信判定只看「是否收到本客户端自报身份」；账号指纹未经门户签名，只做展示分组，不进权限判定。
- 所有发现数据仅在内存与本地台账，不上传任何服务器；台账可用「注销本地配置」随配置一并清除。
