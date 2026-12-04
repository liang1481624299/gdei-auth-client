# 第三方资源与商标声明 / Third-Party Notices & Trademarks

本文件登记随仓库分发的图标、品牌标识及其授权与商标归属。应用自身代码许可证见根目录 [`LICENSE`](../LICENSE)。

This file records icons and brand marks shipped in the repository, their licenses and trademark owners. The application code license is in [`LICENSE`](../LICENSE).

## 应用主图标 / Application icon

| 文件 | 说明 / Note |
|---|---|
| `assets/app.png`、`assets/app.ico`、`assets/app.iconset/`、`android/res/mipmap-*/ic_launcher.png`、`qml/icons/app.png` | 广东第二师范学院校徽（绿色圆形徽记），由 `docs/assets/school/colleges/logo-green.png` 左侧圆徽裁切、派生多尺寸。 |

- 校徽与校名版权归 **广东第二师范学院（Guangdong University of Education）** 所有；本客户端仅用于标识本校校园网接入场景，不构成学校官方发布或背书。
- 素材采集自学校官网 <https://www.gdei.edu.cn/>（2026-11-23）。

## 平台品牌图标 / Platform brand marks

目录 `qml/icons/brand/`。这些单色矢量仅用于在设备列表、兼容矩阵中标识操作系统 / 发行版，**不代表相关厂商背书**。

These monochrome vectors identify OSes / distros in the device list and compatibility matrix only; they do **not** imply endorsement by the respective vendors.

| 文件 | 平台 | 来源 / Source | 图标授权 / Icon license | 商标归属 / Trademark |
|---|---|---|---|---|
| `windows.svg` | Windows | Font Awesome Free 6.7.2 (`brands/windows`) | CC BY 4.0，Copyright 2024 Fonticons, Inc. | Microsoft / Windows |
| `macos.svg` | macOS / Apple | Font Awesome Free 6.7.2 (`brands/apple`) | CC BY 4.0，Copyright 2024 Fonticons, Inc. | Apple Inc. |
| `android.svg` | Android | Font Awesome Free 6.7.2 (`brands/android`) | CC BY 4.0，Copyright 2024 Fonticons, Inc. | Google LLC / Android |
| `linux.svg` | Linux | Simple Icons (`linux`) | CC0 1.0 Universal | Linus Torvalds / Tux (Linux) |
| `debian.svg` | Debian | Simple Icons (`debian`) | CC0 1.0 Universal | Debian Project |
| `arch.svg` | Arch Linux | Simple Icons (`archlinux`) | CC0 1.0 Universal | Arch Linux |
| `ubuntu.svg` | Ubuntu | Simple Icons (`ubuntu`) | CC0 1.0 Universal | Canonical Ltd. / Ubuntu |

- Font Awesome Free 许可：<https://fontawesome.com/license/free>（Icons: CC BY 4.0；Fonts: SIL OFL 1.1；Code: MIT）。
- Simple Icons：<https://simpleicons.org/>（CC0 1.0；品牌商标仍归各厂商）。
- 采集日期 2026-11-23；Simple Icons 取自其 `develop` 分支，正式发版前宜锁定具体版本 / commit。

## 内置字体 / Bundled fonts

| 文件 | 说明 / Note | 授权 / License |
|---|---|---|
| `qml/fonts/NotoSansSC-Regular.otf`、`NotoSansSC-Bold.otf` | 简体中文 Regular / Bold | SIL OFL 1.1，Copyright Google LLC and Noto contributors |
| `qml/fonts/NotoSansTC-Regular.otf`、`NotoSansTC-Bold.otf` | 繁体中文（台湾字形）Regular / Bold | SIL OFL 1.1，Copyright Google LLC and Noto contributors |
| `qml/fonts/NotoSansJP-Regular.otf`、`NotoSansJP-Bold.otf` | 日语 Regular / Bold | SIL OFL 1.1，Copyright Google LLC and Noto contributors |
| `qml/fonts/OFL-Noto-Sans.txt` | OFL 1.1 许可证全文 | SIL OFL 1.1 |

- 来源 / Source：<https://github.com/notofonts/noto-cjk>（`Sans/SubsetOTF` 静态 OTF，Regular + Bold），采集日期 2026-11-30。
- Noto 字体可随程序打包、分发与商用；按 OFL 要求保留版权声明与许可证文本，不得单独售卖字体本身。
- **Segoe UI 为微软专有字体**：安装包内不打包其 TTF 文件，仅在字体回退链中按家族名引用；Windows 本机使用系统自带 Segoe UI，macOS / Linux / Android 由 Noto Sans 与通用 sans-serif 兜底。

## macOS OCR 运行时 / Bundled macOS OCR runtime

macOS `.app` 的 `Contents/Resources/python` 内置独立 CPython 与本地 OCR 依赖，仅随包分发、不提交仓库。各组件许可如下；wheel 自带许可证文件随运行时保留。

| 组件 / Component | 版本 / Version | 授权 / License |
|---|---|---|
| CPython (python-build-standalone) | 3.12.16 | PSF License 2.0 |
| ddddocr | 1.6.1 | MIT |
| onnxruntime | 1.32.0 | MIT |
| opencv-python | 5.1.0.95 | Apache-2.0 |
| Pillow | 13.0.0 | MIT-CMU |
| numpy | 2.5.5 | BSD-3-Clause AND 0BSD AND MIT AND Zlib AND CC0-1.0 |
| protobuf | 7.36.2 | BSD-3-Clause |
| flatbuffers | 25.12.19 | Apache-2.0 |
| packaging | 26.4 | Apache-2.0 OR BSD-2-Clause |

- 运行时由 `scripts/provision-ocr-runtime-macos.sh` 生成；仅做本机离线推理，不上传图片、不访问外网。
- ddddocr 内置 ONNX 模型随 wheel 分发；本项目不单独再分发模型文件。

## 复用约束 / Usage notes

- 品牌标识保持原始比例，不修改文字、不扭曲造型；软件内仅做单色着色以适配明暗主题。
- 若需对外发布商业版本，应复核各品牌商标使用规范与开源图标授权署名要求。
