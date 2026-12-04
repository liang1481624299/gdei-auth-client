pragma Singleton
// AppState.qml — 桌面版模拟数据与可变状态 / Desktop mock data and mutable UI state.
// 目前由 QML 单例提供；接入真实数据源后由 C++ 注入同名属性即可替换。
import QtQuick

QtObject {
    id: state

    // ---- 账号 / Account ----
    property string userName: "林同学"
    property string userId: "2024051042"
    property string college: "计算机学院"
    property string className: "2024 级软件工程 2 班"
    property string deviceName: "DESKTOP-EDULAB"

    // ---- 连接 / Connection ----
    property bool online: true
    property string ipAddress: "10.16.24.108"
    property string macAddress: "D8:BB:C1:4A:2E:07"
    property string gateway: "10.16.24.1"
    property string dns: "10.16.0.10"
    property string onlineDuration: "03:42:16"
    property string latency: "12 ms"
    // 网络评分不再走 mock：首页绑定 app.networkScore（C++ 聚合真实探测样本）。
    // The network score is no longer mocked: HomePage binds app.networkScore.
    property string quality: "优秀 · 94%"
    property string nicName: "以太网 2"
    property string nicModel: "Realtek PCIe 2.5GbE"
    property string host: "nac.gdei.edu.cn"

    // ---- 发现 / Discovery ----
    property bool discoveryEnabled: true
    property bool visibleToMyDevices: true
    property bool visibleToClass: false
    property bool visibleToCampus: false
    property int trustedNodes: 12
    property int newNodes: 3
    property string heartbeat: "30s"

    // ---- 设置 / Settings ----
    property bool autoLogin: true
    property bool rememberPassword: true
    property bool minimizeToTray: true
    property bool autoStartDiscovery: true
    property bool strictCertificates: true
    property bool localOcr: true
    property int keepAliveMin: 120
    property int keepAliveMax: 180
    property int offlineThreshold: 3
    property int requestTimeout: 8
    property string language: "简体中文"
    property string themeMode: "跟随系统"

    // ---- 页面状态 / Screen states ----
    property string devicesState: "default"
    property string diagnosticsState: "default"
    property string logsState: "default"
    property int selectedDevice: 0

    // ---- 设备集合 / Devices ----
    property var devices: [
        { name: "DESKTOP-EDULAB",   detail: "本机 · Windows 11",     ip: "10.16.24.108", mac: "D8:BB:C1:4A:2E:07", up: "3 小时 42 分", source: "门户 + 发现", status: "当前设备", trusted: true,  icon: "laptop" },
        { name: "林同学的 iPhone", detail: "iOS 18 · 已实名",       ip: "10.16.24.126", mac: "A4:83:E7:19:6C:22", up: "1 小时 08 分", source: "门户 + 发现", status: "在线",     trusted: true,  icon: "phone"  },
        { name: "MacBook Pro",     detail: "macOS 15 · 已实名",     ip: "10.16.24.115", mac: "F0:18:98:3D:11:AB", up: "48 分钟",      source: "门户 + 发现", status: "在线",     trusted: true,  icon: "laptop" },
        { name: "教学机 302",       detail: "Windows 10 · 教育网",   ip: "10.16.24.133", mac: "3C:52:82:7B:90:14", up: "2 小时 11 分", source: "门户",        status: "在线",     trusted: true,  icon: "laptop" },
        { name: "未知设备",         detail: "MAC 前缀属于 TP-Link",  ip: "10.16.24.167", mac: "3C:52:82:••:••:07", up: "12 分钟",      source: "门户",        status: "非可信",   trusted: false, icon: "laptop" }
    ]

    // ---- 最近动态 / Recent activity ----
    property var activities: [
        { title: "校园网认证成功",         detail: "本机已接入教育网，外网访问正常",       time: "13:42", tone: "green", icon: "power"  },
        { title: "发现 3 个内网新节点",     detail: "设备名称与厂商信息已自动补全",         time: "13:40", tone: "blue",  icon: "radar"  },
        { title: "自动保活完成",           detail: "网络状态稳定，无需重新认证",           time: "13:30", tone: "gray",  icon: "shield" },
        { title: "更新了本机设备名称",      detail: "DESKTOP-EDULAB 已保存到本地台账",     time: "12:58", tone: "gray",  icon: "laptop" }
    ]

    // ---- 发现节点 / Discovered nodes ----
    property var nodes: [
        { name: "林同学的 MacBook Pro", detail: "macOS 15 · Apple",       ip: "10.16.24.115", note: "48 分钟前响应", trusted: true,  icon: "laptop", bars: 4 },
        { name: "林同学的 iPhone",      detail: "iOS 18 · Apple",         ip: "10.16.24.126", note: "12 秒前响应",   trusted: true,  icon: "phone",  bars: 4 },
        { name: "教学楼 302 · 教学机",   detail: "Windows 10 · Lenovo",    ip: "10.16.24.133", note: "1 分钟前响应",  trusted: true,  icon: "laptop", bars: 4 },
        { name: "未知设备",             detail: "TP-Link · 未安装本客户端", ip: "10.16.24.167", note: "2 分钟前响应",  trusted: false, icon: "laptop", bars: 3 }
    ]

    // ---- 诊断项 / Diagnostics ----
    property var diagnostics: [
        { title: "网络接口",     detail: "以太网 2 已连接，速率 2.5 Gbps",              time: "4 ms",   ok: true  },
        { title: "校园网环境",   detail: "识别为校内二层局域网，未使用 VPN 或隧道网卡",   time: "8 ms",   ok: true  },
        { title: "Portal 认证",  detail: "校园网已放行，会话 Cookie 正常",                time: "126 ms", ok: true  },
        { title: "DNS 解析",     detail: "nac.gdei.edu.cn 解析至 210.38.64.39",           time: "4 ms",   ok: true  },
        { title: "外网连通性",   detail: "HTTPS 探测成功，未发现丢包",                    time: "12 ms",  ok: true  },
        { title: "内网发现",     detail: "部分节点未响应，可能处于离线状态",              time: "建议",   ok: false }
    ]

    // ---- 日志 / Logs ----
    property var logs: [
        { time: "13:42:08", level: "INFO", title: "校园网认证成功",   detail: "AuthController · 本机已获得外网访问权限，会话有效期 8 小时" },
        { time: "13:42:09", level: "INFO", title: "设备列表已更新",   detail: "DeviceController · 门户返回 8 台设备，合并内网发现与本地台账" },
        { time: "13:40:22", level: "INFO", title: "发现 3 个新的内网节点", detail: "LanDiscovery · 10.16.24.133、10.16.24.145、10.16.24.167" },
        { time: "13:30:16", level: "INFO", title: "保活探测完成",     detail: "KeepAlive · HTTPS 探测成功，延迟 12 ms，无需重新认证" },
        { time: "13:18:04", level: "WARN", title: "内网节点响应超时", detail: "LanDiscovery · 10.16.24.145 已超过 90 秒未发送心跳，已移至非活跃列表" },
        { time: "12:58:43", level: "INFO", title: "更新本机设备名称", detail: "LocalDeviceStore · DESKTOP-EDULAB 已保存至本地台账" },
        { time: "12:45:10", level: "INFO", title: "发现服务已启动",   detail: "LanDiscovery · 使用以太网 2，已隔离 VPN 与隧道网段" }
    ]

    // ---- 排查指南 / Troubleshooting ----
    property var guides: [
        { id: "login",       title: "无法登录校园网",   summary: "先确认网络环境，再检查账号与门户状态。",
          steps: ["确认已连接学校网络。使用校园有线网络、校内 Wi-Fi 或学校 VPN；手机流量与家庭宽带无法访问认证门户。",
                  "确认学校门户本身可用。在浏览器中打开学校统一认证平台，使用同一账号密码尝试登录。",
                  "检查账号是否被限制。如果网页端也无法登录，请联系学校信息中心，不要在客户端反复重试。",
                  "运行网络诊断。检查 DNS、Portal 连通性与网卡选择是否正确。"],
          note: "客户端不会修改学校密码，也不会保存失败请求中的账号或口令。", icon: "lock" },
        { id: "offline",     title: "在线后频繁掉线",   summary: "保活探测会按随机间隔运行，偶发重连属于正常现象。",
          steps: ["确认网线或 Wi-Fi 连接稳定。检查路由器、网卡驱动与校园网供电时段。",
                  "不要同时运行多个认证工具。不同客户端反复认证可能互相覆盖门户会话。",
                  "检查保活间隔。默认在 120–180 秒间随机探测，过短可能被门户限流。",
                  "查看系统日志。搜索“保活”“认证失败”“403”等关键词，确认失败发生的阶段。"],
          note: "", icon: "wifioff" },
        { id: "discovery",   title: "发现不到其他设备", summary: "内网发现只在校内二层局域网运行，不会扫描公网。",
          steps: ["确认双方都安装并运行 GDEI Connect。未安装客户端的设备只会作为非可信节点出现。",
                  "确认连接同一交换网络。部分宿舍楼、教学楼或访客 Wi-Fi 会隔离组播与二层通信。",
                  "确认发现服务已开启。在内网发现页检查开关与网络边界状态。",
                  "等待一个心跳周期。节点默认每 30 秒广播一次，离线 90 秒后清理。"],
          note: "客户端不进行全网段扫描，也不使用 UPnP、端口映射或公网中继。", icon: "radar" },
        { id: "ocr",         title: "验证码无法识别或登录失败", summary: "验证码由本机离线 OCR 识别，图片不会上传。",
          steps: ["核对识别结果。自动识别后请确认字符是否正确，再手动提交。",
                  "缺少 Python 或 OCR 模块时。客户端会自动退回手输，不影响正常认证。",
                  "连续失败时停止尝试。门户可能临时限制登录，请稍后重试或使用学校网页端。",
                  "不要频繁刷新验证码。刷新会使当前验证码失效，并增加门户压力。"],
          note: "", icon: "eye" },
        { id: "logs",        title: "查看与导出日志",   summary: "日志仅保存在本机，可在问题反馈时提供脱敏后的记录。",
          steps: ["打开日志与事件。按级别筛选 INFO、WARN 或 ERROR。",
                  "记录问题发生时间。时间精确到秒，便于对应认证、保活与发现事件。",
                  "导出脱敏日志。密码、Cookie 和 Token 会在导出前自动移除。",
                  "附上网络诊断结果。不要把完整账号密码或验证码写进反馈内容。"],
          note: "", icon: "terminal" }
    ]

    // ---- 设置分组锚点 / Settings anchors ----
    property string settingsSection: "general"

    function resetAll() {
        online = true
        discoveryEnabled = true
        visibleToMyDevices = true
        visibleToClass = false
        visibleToCampus = false
        autoLogin = true
        rememberPassword = true
        minimizeToTray = true
        autoStartDiscovery = true
        strictCertificates = true
        localOcr = true
        language = "简体中文"
        themeMode = "跟随系统"
    }
}
