// src/main.cpp
// 程序入口 / Application entry point.
// 装配核心对象并注入 QML 根上下文；业务逻辑全部在 C++，QML 只做交互。
// Wire up core objects and inject them into the QML root context.
#include <QtGlobal>
#include <QQuickWindow>
#ifdef Q_OS_WIN
#include <QApplication>
#else
#include <QGuiApplication>
#endif
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQmlContext>
#include <QFile>
#include <QDir>
#include <QTextStream>
#include <QStandardPaths>
#include <QDateTime>
#include <QMessageLogContext>
#include <QStringConverter>
#include <QIcon>
#include <QFontDatabase>
#include <QFont>
#include <QStringList>
#include <QTimer>

#include "app/AppController.hpp"
#include "app/DeviceMergeController.hpp"
#include "app/LanDiscoveryController.hpp"
#include "core/OcrBridge.hpp"
#include "app/AccountController.hpp"
#include "app/AuthController.hpp"
#include "app/DeviceController.hpp"
#include "app/EventBridge.hpp"
#include "app/EventBus.hpp"
#include "app/LocalDeviceController.hpp"
#include "app/LogController.hpp"
#include "app/NetworkInfoController.hpp"
#include "app/NetworkScoreController.hpp"
#include "app/DiagnosticsController.hpp"
#include "app/SessionController.hpp"
#include "core/CasClient.hpp"
#include "core/CertificateStore.hpp"
#include "core/ConfigStore.hpp"
#include "core/Constants.hpp"
#include "core/LanAssetStore.hpp"
#include "core/PortalClient.hpp"
#include "core/I18n.hpp"
#include "core/Logger.hpp"
#ifdef Q_OS_WIN
#include "platform/TrayController.hpp"
#endif

using namespace gdei;

#ifdef Q_OS_WIN
using GdeiApplication = QApplication;
#else
using GdeiApplication = QGuiApplication;
#endif

// 阶段轨迹诊断：默认关闭。仅在显式定义 GDEI_DEBUG_STAGE（排障构建）时，
// 才把启动阶段追加写入 TEMP/gdei-stage.log 并安装全局 message handler；
// 常规 / Release 构建下 gcStage 为空内联，不落盘、不常驻 handler。
// Stage trace diagnostics: OFF by default. Define GDEI_DEBUG_STAGE only for
// troubleshooting builds; normal/Release builds get an empty inline stub.
#if defined(GDEI_DEBUG_STAGE)
static void gcStage(const QString& msg) {
    QFile file(QDir::tempPath() + QStringLiteral("/gdei-stage.log"));
    if (file.open(QIODevice::Append | QIODevice::Text)) {
        QTextStream ts(&file);
        ts.setEncoding(QStringConverter::Utf8);
        ts << QDateTime::currentDateTime().toString("HH:mm:ss.zzz") << " " << msg << "\n";
    }
}

static void gcDiagnosticHandler(QtMsgType type, const QMessageLogContext&, const QString& msg) {
    const char* level = "?";
    switch (type) {
    case QtDebugMsg:    level = "DEBUG"; break;
    case QtWarningMsg:  level = "WARN";  break;
    case QtCriticalMsg: level = "CRIT";  break;
    case QtFatalMsg:    level = "FATAL"; break;
    default: break;
    }
    gcStage(QStringLiteral("[%1] %2").arg(QString::fromLatin1(level), msg));
}
#else
static inline void gcStage(const QString&) {}
#endif

// 内置字体：从编译进 qrc 的字体文件注册到 QFontDatabase，保证无外部字体依赖时
// 简体 / 繁体 / 日语都能正确渲染。资源前缀与 qt_add_qml_module 一致。
// Bundled fonts: register qrc fonts into QFontDatabase so SC/TC/JP CJK scripts
// render correctly even when the system lacks matching fonts.
// CJK 字体为 SIL OFL 1.1 的 Noto Sans SC/TC/JP（静态 Regular/Bold），许可证随包
// 置于 qml/fonts/OFL-Noto-Sans.txt。Segoe UI 是微软专有系统字体，只按家族名引用、
// 不打包 TTF 文件；Windows 本机走系统 Segoe UI，其余平台由 Noto / 通用 sans 兜底。
static void gcRegisterBundledFonts() {
    // 资源路径用 ":/..." 形式；Qt 字体加载对 qrc:/ 前缀解析不可靠。
    // Use the ":/..." form; the qrc:/ prefix is not reliably parsed by font loading.
    const QStringList fonts = {
        QStringLiteral(":/GdeiConnect/qml/fonts/NotoSansSC-Regular.otf"),
        QStringLiteral(":/GdeiConnect/qml/fonts/NotoSansSC-Bold.otf"),
        QStringLiteral(":/GdeiConnect/qml/fonts/NotoSansTC-Regular.otf"),
        QStringLiteral(":/GdeiConnect/qml/fonts/NotoSansTC-Bold.otf"),
        QStringLiteral(":/GdeiConnect/qml/fonts/NotoSansJP-Regular.otf"),
        QStringLiteral(":/GdeiConnect/qml/fonts/NotoSansJP-Bold.otf")
    };
    for (const QString& path : fonts) {
        if (!QFile::exists(path)) {
            gcStage(QStringLiteral("[font] resource missing %1").arg(path));
            continue;
        }
        const int id = QFontDatabase::addApplicationFont(path);
        if (id < 0) {
            gcStage(QStringLiteral("[font] failed to load %1").arg(path));
            continue;
        }
        const QStringList fams = QFontDatabase::applicationFontFamilies(id);
        gcStage(QStringLiteral("[font] loaded %1 -> %2")
                    .arg(path, fams.join(QStringLiteral(", "))));
    }
}

int main(int argc, char* argv[]) {
#if defined(GDEI_DEBUG_STAGE)
    qInstallMessageHandler(gcDiagnosticHandler);
#endif
    gcStage(QStringLiteral("=== main entered ==="));
    GdeiApplication app(argc, argv);
    gcStage(QStringLiteral("app created"));
    app.setApplicationName(QStringLiteral("gdei-connect"));
    app.setOrganizationName(QStringLiteral("GDEI"));
    app.setApplicationVersion(gdei::constants::APP_VERSION);
    app.setWindowIcon(QIcon(QStringLiteral(":/GdeiConnect/qml/icons/app.png")));

    // 先注册内置字体，再设置全局字体与回退链；必须在 QML 加载前完成。
    // Register bundled fonts before setting the global font and fallback chain.
    gcRegisterBundledFonts();
    {
        // 主字体：优先系统 Segoe UI（Windows 自带，不打包）；拉丁与 CJK 字形
        // 由回退链中的 Noto Sans 补齐。Primary family prefers the system
        // Segoe UI (not bundled); Latin and CJK glyphs come from the fallback chain.
        QFont baseFont(QStringLiteral("Segoe UI"));
        baseFont.setPixelSize(13);
        app.setFont(baseFont);

        // 应用级字体回退：按书写系统（中文 / 日语）依次兜底，内置字体优先，
        // 其次同语言系统字体，最后通用 sans-serif。繁简共用 Han 脚本，
        // 内置 Noto Sans SC 覆盖简体、Noto Sans TC 覆盖繁体、Noto Sans JP 覆盖日语。
        // Application-level fallback per script: bundled first, then system CJK,
        // then generic sans-serif.
        // 注意：setApplicationFallbackFontFamilies 自 Qt 6.8 起才提供；
        // 6.5/6.4 等旧版 Qt 无此 API，跳过显式回退链，交由系统默认字体合并兜底。
        // This API exists since Qt 6.8; on older Qt the system font fallback handles merging.
#if QT_VERSION >= QT_VERSION_CHECK(6, 8, 0)
        const QStringList han = {
            QStringLiteral("Noto Sans SC"), QStringLiteral("Noto Sans TC"),
            QStringLiteral("Noto Sans JP"), QStringLiteral("Microsoft YaHei"),
            QStringLiteral("PingFang SC"), QStringLiteral("PingFang TC"),
            QStringLiteral("sans-serif")};
        const QStringList ja = {
            QStringLiteral("Noto Sans JP"), QStringLiteral("Yu Gothic"),
            QStringLiteral("MS Gothic"), QStringLiteral("sans-serif")};
        const QStringList latin = {
            QStringLiteral("Segoe UI"), QStringLiteral("sans-serif")};
        QFontDatabase::setApplicationFallbackFontFamilies(QChar::Script_Common, latin);
        QFontDatabase::setApplicationFallbackFontFamilies(QChar::Script_Han, han);
        QFontDatabase::setApplicationFallbackFontFamilies(QChar::Script_Katakana, ja);
        QFontDatabase::setApplicationFallbackFontFamilies(QChar::Script_Hiragana, ja);
#endif
    }

    // 强制 Basic 样式：本项目深度自定义了控件的 background / contentItem / indicator，
    // 只有非原生样式（Basic/Fusion/Material）才允许这些定制；原生样式会忽略定制，
    // 导致全平台（Windows/macOS/Linux/Android）UI 不按设计渲染。在 engine.load 前设置。
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    // 持久化配置 / Persistent settings.
    ConfigStore config;
    config.load();

    Logger logger;
    I18n i18n;
    i18n.setLang(config.lang());
    QObject::connect(&i18n, &I18n::langChanged, &config, [&] {
        config.setLang(i18n.lang());
    });

    AuthController auth(&config, &logger, &i18n);
    LogController logs(&logger);
    // 验证码 OCR 侧车：识别结果由控制器编排静默提交；缺运行时自动降级手输。
    // Captcha OCR sidecar: controller orchestrates silent submission; degrades to manual.
    OcrBridge ocrBridge(&config, &logger);
    DeviceController portalDevices(&config, &logger, &i18n, &ocrBridge);
    AccountController account(&config, &logger, &i18n);
    // 统一身份认证（CAS）：登录后提供真实姓名 / 学号，不参与 captive 入网认证。
    // Unified identity (CAS): real name / student id; never part of captive auth.
    CasClient casClient(&config, &logger);
    SessionController session(&auth, &config, &i18n);
    LocalDeviceController localDevices(&config, &auth, &i18n);
    NetworkInfoController network(&config);
    DiagnosticsController diagnostics(&config);
    // 今日网络评分：从保活探测的 RTT / 成败采样聚合，当日聚合走 QSettings。
    // Today's network score: aggregates keep-alive probe RTT/outcome, persisted daily.
    NetworkScoreController networkScore(&auth);
    // 用户导入的 CA 信任锚：只追加信任，不放宽证书校验。
    CertificateStore certificates;
    if (auth.portal()) {
        auth.portal()->setCaCertificates(certificates.trustedCertificates());
    }
    QObject::connect(&certificates, &CertificateStore::changed, &certificates, [&] {
        if (auth.portal()) {
            auth.portal()->setCaCertificates(certificates.trustedCertificates());
        }
    });
    EventBus events;
    EventBridge eventBridge(&events, &auth, &session, &localDevices,
                            &portalDevices, &network, &config,
                            auth.keepAlive(), auth.portal());
    // 内网发现：登录成功后按设置自动开始（VPN/隧道网段在引擎内被排除）。
    // LAN discovery: starts automatically after sign-in when enabled; tunnel/VPN
    // subnets are filtered out inside the engine.
    LanDiscoveryController lanDiscovery(&logger);
    // 本地设备台账：把「这台机器叫什么」记在本地，下次登录直接补全。
    // Local ledger: remembers device names across restarts, no server involved.
    LanAssetStore lanAssets;
    lanAssets.load();
    // 「设备」页的三路合并视图：门户设备 × 内网发现 × 本地台账。
    // Three-way merged view for the Devices tab.
    DeviceMergeController deviceMerge(&portalDevices, &lanDiscovery, &lanAssets);
    // 昵称与账号指纹：昵称随身份广播，指纹只用于「我的设备」分组。
    // Nickname rides the identity blob; the tag only groups same-account devices.
    lanDiscovery.setNickname(config.discoverNickname());
    QObject::connect(&config, &ConfigStore::discoverNicknameChanged, &lanDiscovery, [&] {
        lanDiscovery.setNickname(config.discoverNickname());
    });
    auto refreshAccount = [&] {
        const QString user = config.username();
        const QString pass = config.password();
        if (user.isEmpty() || pass.isEmpty()) {
            lanDiscovery.clearAccount();
        } else {
            lanDiscovery.setAccount(user, pass);
        }
    };
    QObject::connect(&config, &ConfigStore::usernameChanged, &lanDiscovery, refreshAccount);
    QObject::connect(&config, &ConfigStore::passwordChanged, &lanDiscovery, refreshAccount);
    refreshAccount();

    // 自动开始：已通过 captive 认证或已登录应用会话，即视为处在校内二层环境。
    // Auto-start once captive auth is online or the app session is signed in.
    auto startIfWanted = [&] {
        if (!config.discoverAutoStart() || lanDiscovery.running())
            return;
        // 网络环境门禁：仅校内二层 LAN 启用发现；VPN/隧道/外网或仅有隧道网卡时不拉引擎。
        // Network gate: discovery starts only on the campus L2 LAN; VPN/tunnel/external
        // or a tunnel-only adapter set keeps the engine stopped.
        if (!network.hasEligibleLanNic())
            return;
        // 统一身份认证成功也代表用户已登录：即使 captive 在线态尚未刷新，
        // 也应按“上线后自动开始发现”启动内网发现。
        if (auth.online() || session.loggedIn() || casClient.authenticated())
            lanDiscovery.start();
    };
    QObject::connect(&auth, &AuthController::onlineChanged, &lanDiscovery, startIfWanted);
    QObject::connect(&session, &SessionController::loggedInChanged, &lanDiscovery, startIfWanted);
    QObject::connect(&network, &NetworkInfoController::campusChanged, &lanDiscovery, startIfWanted);
    QObject::connect(&casClient, &CasClient::authenticatedChanged,
                     &lanDiscovery, startIfWanted);

    // 登录后拉取门户在线设备，首页与侧栏计数才能反映真实数据。
    // Load portal devices after sign-in so the dashboard and sidebar show real counts.
    auto loadPortalDevices = [&] {
        if (!session.loggedIn())
            return;
        if (portalDevices.authenticated())
            portalDevices.refreshDevices();
        else
            portalDevices.startSilentLogin();
    };
    QObject::connect(&session, &SessionController::loggedInChanged,
                     &portalDevices, loadPortalDevices);

    AppController controller(&config, &logger, &i18n, &auth, &logs, &session,
                             &localDevices, &network, &diagnostics, &events,
                             &portalDevices, &account,
                             &certificates, &lanDiscovery, &deviceMerge, &ocrBridge,
                             &casClient, &networkScore);
    gcStage(QStringLiteral("controller ready"));

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("app"), &controller);

    // 入口 QML 位于编译期资源中；路径由 qt_add_qml_module 的资源前缀与文件相对位置决定。
    // The entry QML lives in the compiled resource; the path follows the module's
    // resource prefix plus the file's relative position. load(QUrl) is used to stay
    // compatible with Qt 6.4 (Debian bookworm), which lacks loadFromModule (6.5+).
    // 手机 / 平板走响应式的 MainMobile.qml；桌面走新的固定 1280×800 桌面版 Main.qml。
    // Mobile platforms load the responsive MainMobile.qml; desktop loads the new
    // fixed 1280×800 desktop Main.qml. Entry selection lives here so the desktop
    // redesign never replaces the mobile shell.
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    const QUrl url(QStringLiteral("qrc:/GdeiConnect/qml/MainMobile.qml"));
#else
    const QUrl url(QStringLiteral("qrc:/GdeiConnect/qml/Main.qml"));
#endif
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     &app, []() { gcStage(QStringLiteral("!!! objectCreationFailed")); QGuiApplication::exit(-1); });
    gcStage(QStringLiteral("loading ") + url.toString());
    engine.load(url);

    // VISUAL-CHECK: render the window to a PNG and exit (development only).
    for (const QString& arg : app.arguments()) {
        if (!arg.startsWith(QStringLiteral("--grab=")))
            continue;
        const QString grabPath = arg.mid(7);
        if (auto* grabWindow = qobject_cast<QQuickWindow*>(engine.rootObjects().value(0))) {
            QTimer::singleShot(1800, &app, [grabWindow, grabPath]() {
                grabWindow->grabWindow().save(grabPath, "PNG");
                QCoreApplication::quit();
            });
        }
    }

    gcStage(QStringLiteral("loaded, rootObjects=%1").arg(engine.rootObjects().size()));

#ifdef Q_OS_WIN
    // Windows 托盘只转发窗口与认证指令，不持有网络或配置业务逻辑。
    if (auto* window = qobject_cast<QQuickWindow*>(engine.rootObjects().value(0))) {
        new TrayController(window, &session, &auth, &i18n, &app);
    }
#endif

    // 启动标定在线态，并在需要时恢复连接。两种情形分开处理：
    //  - 已在线：只启动保活，绝不重复上线（重复上线会把正在联网的设备踢下线）；
    //  - 确认离线：才真正登录，把设备拉回校园网。
    // Probe first, then decide: an already-online device must never be re-sent an
    // "online" request, but an offline one should still be recovered.
    if (config.autoLogin() && !config.username().isEmpty()
        && !config.password().isEmpty()) {
        session.ensureConnected();
    } else {
        // 未开自动登录：只做只读探测，显示初始在线态。
        auth.refreshStatus();
    }

    // 启动后补一次：在线态可能在上面的 connect 之前就绪。
    // One late pass: the online state may have settled before the hookups above.
    QTimer::singleShot(1500, &lanDiscovery, startIfWanted);

    QObject::connect(&app, &QGuiApplication::aboutToQuit, &config, &ConfigStore::save);
    // 台账在退出前落盘一次，防止最后的合并结果随进程消失。
    // Flush the ledger on exit so the latest merge result is not lost.
    QObject::connect(&app, &QGuiApplication::aboutToQuit, &lanAssets, &LanAssetStore::save);
    return app.exec();
}
