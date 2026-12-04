# qml/ — 桌面端界面 / Desktop UI

本目录是 GDEI Connect 的 Qt Quick 界面层。`qml/Main.qml` 是**桌面端入口**（1280×800 固定窗口），
`qml/MainMobile.qml` 保留原移动端主框架。

## 目录

```
qml/
├── Main.qml                  桌面端入口：路由表 + devShow 出图钩子
├── MainMobile.qml            原移动端主框架（保留）
├── desktop/
│   ├── theme/Theme.qml       设计令牌（颜色 / 字号 / 圆角 / 尺寸），singleton
│   ├── state/AppState.qml    跨页面导航选择状态，singleton
│   ├── components/           共用控件（侧栏、顶栏、状态栏、按钮、卡片…）
│   ├── screens/              十个页面 + AppShell 外壳
│   ├── icons/                桌面版图标 SVG
│   └── assets/app.png        应用图标
├── icons/  pages/  theme/    原移动端资源与页面（保留）
└── fonts/                    内置 Noto Sans SC/TC/JP（SIL OFL）
```

## 页面与路由

| 路由 | 页面 | 设计稿 |
|---|---|---|
| `home` | `desktop/screens/HomePage.qml` | home.html |
| `devices` | `desktop/screens/DevicesPage.qml` | devices.html |
| `device-detail` | `desktop/screens/DeviceDetailPage.qml` | device-detail.html |
| `discover` | `desktop/screens/DiscoverPage.qml` | discover.html |
| `account` | `desktop/screens/AccountPage.qml` | account.html |
| `diagnostics` | `desktop/screens/DiagnosticsPage.qml` | diagnostics.html |
| `logs` | `desktop/screens/LogsPage.qml` | logs.html |
| `settings` | `desktop/screens/SettingsPage.qml` | settings.html |
| `login` | `desktop/screens/LoginPage.qml` | login.html |
| `troubleshooting` | `desktop/screens/TroubleshootingPage.qml` | troubleshooting.html |

页面之间用 `navigationRequested(screen)` 信号切换，由 `Main.qml` 的 `navigate()` 统一处理。

## 运行

独立渲染（不编 C++，适合出图与界面走查）：

```powershell
$qt = "<Qt 6 安装目录>/6.8.3/mingw_64"
$env:QML_IMPORT_PATH = "$qt/qml"
& "$qt/bin/qml.exe" qml/Main.qml
```

完整应用（含业务逻辑）走工程根 CMake：

```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release
```

`QQuickStyle` 由 `src/main.cpp` 固定为 `Basic`；独立用 `qml.exe` 渲染时也必须是 Basic，
否则 `TextField` 等控件的自定义 `background` 会被原生样式忽略。

## 出图钩子 / devShow

`Main.qml` 根窗口提供：

```qml
// screen：设计文件名去掉 .html（如 "home"）；state：状态名，默认状态传 ""
function devShow(screen, state)
```

它切到对应页面，并把状态名交给 `pageState`（设备 / 诊断 / 日志三屏）或 `activeSection`（设置页）。

## 状态

- `devices`：`default`（全部设备）/ `empty`（空列表）/ `ledger`（历史台账）
- `diagnostics`：`default`（检查完成）/ `running`（检查中）/ `error`（发现问题）
- `logs`：`default`（全部）/ `events`（事件）/ `errors`（仅错误与警告）

## 数据接入

桌面版页面通过 `app`（`AppController`）读取真实控制器数据：认证、设备合并、
内网发现、日志、网络信息与诊断结果均来自 C++。`state/AppState.qml` 只保留
「从列表点开设备详情」时页面之间传递的 MAC / IP，不再存放业务数据。

## 字体

`components/FontSetup.qml` 通过 `FontLoader` 加载工程已打包的 Noto Sans SC，
成功后写入 `Theme.preferredFont`，界面字体自动切换到内置字体；缺失时回退系统字体。
