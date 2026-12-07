# 打包脚本 / Packaging

平台部署脚本统一收口在本目录；CI（`.github/workflows/release.yml`）按平台调用对应脚本。

## 目录结构

```
packaging/
├── windows/deploy.ps1   # windeployqt 收集 Qt 运行库 / 插件 / QML，归档 zip
├── macos/deploy.sh      # macdeployqt 收编框架，hdiutil 制作 dmg
└── linux/deploy.sh      # cmake --install 收编 Qt 运行时为自包含目录，归档 tar.gz（Debian / Arch 通用，目标机无需装 Qt）
```

## 产物输出位置

各平台最终分发包统一输出到仓库根 `artifacts/<平台>/`：`windows/`、`macos/`、`debian/`、`arch/`、`android/`；该目录内容被 `.gitignore` 忽略，仅保留骨架与 `artifacts/README.md`。中间编译目录为 `build/`、`build-android/`，不属于产物目录。

## 发布产物命名 / Asset naming

Release 资产按「平台 + 架构 + 扩展名」命名，tag 推送时由 `.github/workflows/release.yml` 在打包完成后统一改名：

| 平台 | 资产名 |
|---|---|
| Windows 10/11 x64 | `Windows-10-x86_64.zip` |
| macOS 15 Apple Silicon | `macOS-15-arm64.dmg`（同名 `.sha256`） |
| Debian 12 amd64 | `Debian-12-amd64.deb` |
| Arch Linux amd64 | `Arch-Linux-amd64.tar.gz`；若出原生包则为 `Arch-Linux-amd64.pkg.tar.zst` |
| Android arm64-v8a + x86_64 | `Android-arm64-v8a_x86_64.apk`；未签名时为 `...-unsigned.apk`，只进工作流构件 |

命名只用 ASCII 字母、数字、连字符与下划线。GitHub 上传时会把资产名里的空格替换成点，因此不写空格。

## 产物现状与目标 / Current vs Target


| 平台 | 架构 | 目标产物 | 当前 CI 产物 | 说明 |
|---|---|---|---|---|
| Windows | x64 / ARM64 | NSIS exe 安装包 | x64：`Windows-10-x86_64.zip`；ARM64 实验性构建 | windeployqt 收编 Qt 库/插件/QML，并 `--compiler-runtime` 部署编译器运行时；MSVC 链路额外从 VS Redist/VC Tools 兜底拷贝 msvcp140/vcruntime140/concrt140 等 CRT，保证干净机免装 VC++ Redist 即可启动；打包前做关键依赖 + 运行时二选一完整性校验，缺任一项直接失败；已移除未使用的 qsqlpsql/qsqlodbc 悬空驱动。NSIS 安装包待 CPack 在带 NSIS 工具链的 Runner 生成；ARM64 产物名待按架构拆分 |
| macOS | x64（Intel）/ ARM64（Apple Silicon） | dmg | `macOS-15-arm64.dmg` | macdeployqt 收编后 hdiutil 打包；未签名 / 未公证，待补 |
| Ubuntu 24.04 | x64 / ARM64 | 自包含 tar.gz（deb 可选） | 系统 Qt 构建产物归档 | 原生 runner 验证编译；ARM64 走 `ubuntu-24.04-arm` |
| Debian (bookworm) | x64 | deb | `Debian-12-amd64.deb` | 通用保底产物为自包含 `Arch-Linux-amd64.tar.gz`（Qt 库 + 插件 + QML 已打包，解压即用）；deb 可在 Debian 容器内用 CPack 生成，`dpkg-shlibdeps` 声明系统动态依赖 |
| Arch Linux | x64 | `pkg.tar.zst` | `Arch-Linux-amd64.tar.gz`（自包含） | 自包含 tar.gz 解压即用，目标机无需预装 Qt；`pkg.tar.zst` 原生包待补 PKGBUILD；ARM64 待自托管 runner |
| Android | arm64-v8a / x86_64 | 双 ABI 合并 apk | 实验性脚手架（`continue-on-error` 不阻塞主线）；已配签名 Secrets 时出 `Android-arm64-v8a_x86_64.apk` 并在 tag 推送时挂 Release，缺 Secrets 回退 `...-unsigned.apk` / debug 包，仅作工作流构件保留 | Qt for Android + NDK 26.1 / JDK17 / Gradle 工具链已跑通；真机安装、旋转、触控与后台保活验证待补，其余 ABI 未纳入 |

## 依赖分发原则

- 应用级运行依赖（Qt 库、QML 插件、imageformats 等）随安装包分发，用户无需手动安装 Qt；Windows 下编译器运行时（MSVC CRT / MinGW 运行时三件套）也随包分发，解压即可运行。
- 系统底层依赖（glibc、X11 / Wayland、dbus、Cocoa / Foundation / Security、Android 运行时）由目标设备系统提供，不强行静态打包。
- 无法随包分发的系统级依赖，需在 README 与发布说明中列明，不宣称“完全零依赖”。
