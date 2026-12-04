# 验证码 OCR 识别设计（ddddocr Python 侧车 + CPython 桥接）/ Captcha OCR Design

## 1. 背景与目标 / Background & Goals

门户登录现有两套同源验证码链路，均为「拉取图形验证码 → 用户手输 → 提交」：

| 链路 | 门面 / Controller | 门户客户端 | QML 界面 |
|---|---|---|---|
| 账户自助门户 | `AccountController` | `AccountPortalClient` | `qml/pages/MinePage.qml`（码变量 `accountCode`） |
| 设备门户 | `DeviceController` | `DevicePortalClient` | `qml/components/DevicePanel.qml`（码变量 `codeText`） |

目标：引入 [ddddocr](https://github.com/sml2h3/ddddocr) 在**本机离线**识别图形验证码，把结果回填到输入框，减少手输。账户自助门户维持「仅回填、人工提交」；**设备门户**在 OCR 开启且凭据齐备时，由控制器在后台静默走「拉码 → 识别 → 提交」，失败降级回手输表单。

硬性边界（不可突破）：

- 图片识别纯本地 onnxruntime CPU 推理，**不上传图片、不访问外网**。
- 静默自动提交仅限设备门户，且受 `ocr_enabled` 开关、凭据齐备、侧车可用三重前置门禁；账户门户仍只回填、不自动提交。
- 不替代学校官方 NAC 签名身份鉴权；不缓存全校学生信息。

## 2. 关键决策 / Decisions

| 决策点 | 落定选择 | 理由 / 备选排除 |
|---|---|---|
| 桥接形态 | **子进程侧车**：`QProcess` 拉起常驻 CPython，stdin/stdout 行分隔 JSON | 工具链 embeddable Python 无 `Python.h` / `python312.lib`，进程内嵌入当前链接不了；嵌入解释器跨平台打包重、Android 不可用。侧车隔离：Python 崩溃/卡死不拖垮主进程，超时可重启 |
| 回填 vs 自动提交 | 账户门户**仅回填**；设备门户**静默自动提交**（控制器编排，最多自动重试 1 次，二次失败转人工） | 设备页诉求是免二次点按；自动提交受前置门禁与重试上限约束，避免刷爆门户登录失败次数；账户门户资料解析仍为 TODO，暂不接静默链路 |
| 覆盖范围 | 账户 + 设备两套门户**共用**同一个 `OcrBridge` 实例与接口 | 识别逻辑一致，避免双份维护；`requestId` 区分来源 |
| 依赖分发 | macOS 出包内置独立 Python + `ddddocr` 运行时；其他平台仍可降级，检测不到运行时/模块即退回手输；Android 编译为不可用桩 | macOS 开箱即用优先；运行时随 `.app` 分发，压缩后约百 MB；Android 不嵌入 CPython |

## 3. 文件清单 / Files

| 文件 | 职责 |
|---|---|
| `scripts/python/ocr_bridge.py` | 常驻 CPython 侧车；行 JSON 协议；`DdddOcr` 惰性单例；缺模块/异常不杀进程 |
| `scripts/python/requirements-ocr.txt` | 桌面 Python 侧车依赖（`ddddocr>=1.5.6`），Android 不安装 |
| `src/core/OcrBridge.hpp` / `.cpp` | C++ 桥接类：`QProcess` 常驻、序号映射、超时/崩溃重启、降级判定、运行时与脚本路径解析 |
| `src/core/ConfigStore.*` | 配置键 `ocr_enabled`（默认 `true`）：属性 / 持久化 / 复位 / 信号全套 |
| `qml/pages/MinePage.qml` | 账号码：图片到达触发识别，`recognized` 成功回填 `accountCode`（仅回填，人工提交） |
| `src/app/DeviceController.*` | 设备门户静默链路：`startSilentLogin()` 编排拉码→识别→提交；`silentActive` / `needsManual` 状态；最多重试 1 次后降级手输 |
| `qml/components/DevicePanel.qml` | 设备码：静默进行中显示进度骨架；降级后展开手输表单，回填 `codeText` |
| `src/main.cpp` / `src/app/AppController.*` / `CMakeLists.txt` | 装配：构造 `OcrBridge` 注入 `AppController`，暴露为 `app.ocr` |

## 4. 进程间协议 / IPC Protocol

### C++ → Python

```json
{"id": "<内部序号>", "method": "ping"}
{"id": "<内部序号>", "method": "ocr", "image": "<base64 jpeg/png>", "beta": false}
```

### Python → C++

```json
{"id": "<内部序号>", "ok": true,  "text": "<识别文本>"}
{"id": "<内部序号>", "ok": false, "error": "<错误码>", "message": "<细节>"}
```

Python 侧错误码：

| error | 含义 |
|---|---|
| `no-module` | 未安装 `ddddocr`（运行时不可用，C++ 侧标记降级） |
| `empty-image` | 图片 base64 为空或解码后为空 |
| `ocr-failed` | 初始化或识别抛异常 |
| `bad-json` | 输入行不是合法 JSON，进程继续存活 |
| `unknown-method` | 未知 `method` |

C++ 侧错误码（经 `recognized(requestId, text, error)` 回传，`error` 为空串表示成功）：

| error | 含义 |
|---|---|
| `disabled` | 配置 `ocr_enabled=false` |
| `unsupported` | Android 平台桩，不携带侧车 |
| `empty-image` | 入图为空或 data URL 剥离后为空 |
| `unavailable` | 进程未拉起 / 未在运行 |
| `process-restart` | 重启中，待决请求失败 |
| `process-exited` / `process-error` | 侧车退出或进程错误 |
| `timeout` | 单请求超时（8s，覆盖首次模型冷加载） |

## 5. 桥接行为 / Bridge Behavior

- **运行时解析顺序**：环境变量 `GDEI_OCR_PYTHON` → macOS 包内 `<appDir>/../Resources/python/bin/python3`（兼容 `Frameworks/python`）→ 打包目录 `<appDir>/python/python.exe`（Win）/ `python3`（Unix）→ 工具链缓存 `~/.cache/gdei-toolchain/python/` → 系统 `PATH` 解析。
- **脚本候选**：`<appDir>/scripts/python/ocr_bridge.py` → `<appDir>/../scripts/python/ocr_bridge.py` → `<appDir>/python/ocr_bridge.py`。
- **进程模型**：`QProcess` 常驻；首次 `recognize` 惰性拉起；超时/崩溃后重启，待决请求按对应错误码失败，不挂起 UI。
- **序号映射**：C++ 内部 `m_seq` 与 UI 传入的 `requestId`（`"account"` / `"device"`）分离；响应按序号回查，再原样回传 `requestId`。
- **图片入参**：接受 `data:image/...;base64,...` data URL 或裸 base64；侧车前剥离 data URL 前缀。
- **配置开关**：`ocr_enabled=false` 时 `available=false`，`recognize` 直接回 `disabled`，不拉进程。
- **Android**：`available=false`，`recognize` 回 `unsupported`。

## 6. 降级链 / Fallback Chain

运行时缺失 → 侧车脚本缺失 → Python 模块缺失 → 进程崩溃 / 退出 → 单请求超时 → 识别异常。

任一环节失败：设备门户静默链路停止自动重试（重试上限 1 次），置 `needsManual=true` 展开手输表单；账户门户不回填、保持手输。界面仍走原有验证码刷新与提交流程。

## 7. 打包与依赖约束 / Packaging

- macOS 出包默认内置完整 OCR 运行时：`scripts/provision-ocr-runtime-macos.sh` 下载可搬迁的 CPython 3.12，按 `requirements-ocr.txt` 安装依赖，裁剪测试/文档/Tk/未使用模型后放进 `Contents/Resources/python`。
- `.app` 同时携带 `Contents/scripts/python/ocr_bridge.py`；`OcrBridge` 优先使用包内解释器。运行时或模块缺失时仍按设计降级为人工验证码，不阻塞 CAS 登录、内网发现与本机台账。
- 运行时不提交仓库：默认生成在 `artifacts/macos/ocr-runtime`（已被 `.gitignore` 忽略），由 `scripts/build-macos.sh` 自动准备；设置 `GDEI_SKIP_OCR_RUNTIME=1` 可跳过并回退本机 Python。
- 依赖构成：`ddddocr`（含内置 ONNX 模型）、`onnxruntime`（CPU）、`opencv-python`、`Pillow`、`numpy`；均为本地推理，无外网调用。
- Android 包**不携带**本侧车与任何 Python 运行时；对应能力为编译期桩。
- 体积参考：裁剪后运行时约 250 MB，DMG 压缩后增量约百 MB；macdeployqt 后统一 ad-hoc 重签并 `codesign --verify --deep --strict`。

## 8. 实测记录（2026-11-28）/ Test Notes

- 工具链 Python 3.12.8；安装 `ddddocr 1.6.1`、`opencv-python 5.1.0.95`（`onnxruntime 1.32.0` / `numpy 2.5.5` / `Pillow 13.0.0` 已存在）。
- 协议回环（未装模块时）：`ping` → `pong`；缺模块 OCR → `no-module` 且进程存活继续应答；空图 → `empty-image`；坏 JSON → `bad-json` 不杀进程。
- 真实链路冒烟：合成位图验证码图送入侧车，返回 `ok:true` 与识别文本。合成位图字体非典型门户验证码，**识别精度不作结论**；准确率待真实门户样本复测。
- 编译：`cmake --build build` 退出码 0，`OcrBridge.cpp` 无新增 warning/error；`qmllint` 仅余仓库既有的 unqualified access 风格告警。

## 9. 未决项 / Open Items

- **字符集限定**：是否调 `set_ranges` 限定门户验证码字符集（数字 + 大小写字母），待真实样本观察后定。
- **模型选择**：默认旧模型（`common_old`）vs beta 新模型（`common`），待真实验证码样本准确率对比。
- **设置页开关 UI**：配置键已落库；高级设置保存走 `saveAdvancedSettings(QVariantMap)` 范式，开关界面待接。
- **账户门户静默提交（未接）**：设备门户已落静默链路；账户门户待 `parseProfile` 主页样本补齐后，再按同构控制器链路接入，当前维持仅回填。
- **真实样本准确率复测**：在校内认证环境拉取真实门户验证码，比对识别成功率与字符分布。

## 10. 合规边界 / Compliance Boundary

- 模块只做本地离线识别；图片不离开本机，不产生外发请求。
- 不做公网 P2P、不打洞、不做端口映射；本模块与内网发现/传输通道相互独立。
- 身份信任仍唯一依赖学校官方 NAC 门户签名；OCR 仅为录入辅助，不参与鉴权判定。
