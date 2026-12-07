# CMakeLists.txt — gdei-auth-client 广东第二师范学院网络客户端
# Single-source, single CMake build. Fixed Qt6, C++20, Qt Quick/QML.
# 单一源码、单一 CMake；固定 Qt6，不维护 Qt5 分支。
cmake_minimum_required(VERSION 3.16)
project(gdei-auth-client VERSION 0.3.6 LANGUAGES CXX)

# ---- 标准 / Language standard ----
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

# ---- Qt6 固定依赖 / Fixed Qt6 dependencies ----
find_package(Qt6 REQUIRED COMPONENTS
    Core Quick QuickControls2 Network Qml Svg Core5Compat
)
if(WIN32)
    find_package(Qt6 REQUIRED COMPONENTS Widgets)
endif()

# ---- macOS: drop the removed AGL.framework from Qt's link interface ----
# AGL.framework was removed from modern macOS SDKs. Qt 6.5's FindWrapOpenGL still
# references it via WrapOpenGL::WrapOpenGL, transitively linked by Qt6::Gui.
# Recursively strip any AGL reference from the imported targets' link interface.
if(APPLE)
    set_property(GLOBAL PROPERTY _gc_agl_seen "")
    function(_gc_strip_agl _tgt)
        if(NOT TARGET "${_tgt}")
            return()
        endif()
        get_property(_seen GLOBAL PROPERTY _gc_agl_seen)
        if("${_tgt}" IN_LIST _seen)
            return()
        endif()
        set_property(GLOBAL APPEND PROPERTY _gc_agl_seen "${_tgt}")
        get_target_property(_libs "${_tgt}" INTERFACE_LINK_LIBRARIES)
        if(_libs)
            set(_filtered ${_libs})
            list(FILTER _filtered EXCLUDE REGEX "AGL")
            if(NOT "${_filtered}" STREQUAL "${_libs}")
                set_target_properties("${_tgt}" PROPERTIES
                    INTERFACE_LINK_LIBRARIES "${_filtered}")
            endif()
            foreach(_dep IN LISTS _libs)
                _gc_strip_agl("${_dep}")
            endforeach()
        endif()
    endfunction()
    get_property(_gc_imported DIRECTORY PROPERTY IMPORTED_TARGETS)
    foreach(_gc_t IN LISTS _gc_imported)
        _gc_strip_agl("${_gc_t}")
    endforeach()
    foreach(_gc_qt_mod Qt6::Core Qt6::Gui Qt6::Quick Qt6::Qml Qt6::Svg Qt6::Network WrapOpenGL::WrapOpenGL)
        _gc_strip_agl("${_gc_qt_mod}")
    endforeach()
endif()

# ---- 源码 / Sources ----
set(APP_SOURCES
    src/main.cpp
    src/core/Logger.cpp
    src/core/SecretStore.cpp
    src/core/secretstore_win.cpp
    src/core/secretstore_mac.cpp
    src/core/secretstore_fallback.cpp
    src/core/ConfigStore.cpp
    src/core/LocalDeviceStore.cpp
    src/core/LanAssetStore.cpp
    src/core/BodyDecoder.cpp
    src/core/CertificateStore.cpp
    src/core/FormEncoding.cpp
    src/core/SessionCookieJar.cpp
    src/core/PortalClient.cpp
    src/core/DevicePortalClient.cpp
    src/core/AccountPortalClient.cpp
    src/core/CasRsa.cpp
    src/core/CasClient.cpp
    src/core/OcrBridge.cpp
    src/core/NicSelector.cpp
    src/platform/RouteBinder.cpp
    src/core/SelfServiceCodec.cpp
    src/core/KeepAlive.cpp
    src/core/I18n.cpp
    src/net/DnsCodec.cpp
    src/net/NetbiosName.cpp
    src/net/NeighborCache.cpp
    src/net/OuiDatabase.cpp
    src/net/ServiceProbe.cpp
    src/net/SsdpProbe.cpp
    src/net/LanDiscovery.cpp
    src/app/AuthController.cpp
    src/app/DeviceController.cpp
    src/app/AccountController.cpp
    src/app/LocalDeviceController.cpp
    src/app/NetworkInfoController.cpp
    src/app/NetworkScoreController.cpp
    src/app/DiagnosticsController.cpp
    src/app/SessionController.cpp
    src/app/EventBus.cpp
    src/app/EventModel.cpp
    src/app/EventBridge.cpp
    src/app/LogController.cpp
    src/app/AppController.cpp
    src/app/LanDiscoveryController.cpp
    src/app/DeviceMergeController.cpp
)

set(APP_HEADERS
    src/core/Constants.hpp
    src/core/Types.hpp
    src/core/Logger.hpp
    src/core/SecretStore.hpp
    src/core/ConfigStore.hpp
    src/core/LocalDeviceStore.hpp
    src/core/LanAssetStore.hpp
    src/core/BodyDecoder.hpp
    src/core/CertificateStore.hpp
    src/core/FormEncoding.hpp
    src/core/SessionCookieJar.hpp
    src/core/PortalClient.hpp
    src/core/DevicePortalClient.hpp
    src/core/AccountPortalClient.hpp
    src/core/CasRsa.hpp
    src/core/CasClient.hpp
    src/core/OcrBridge.hpp
    src/core/NicSelector.hpp
    src/platform/RouteBinder.hpp
    src/core/SelfServiceCodec.hpp
    src/core/KeepAlive.hpp
    src/core/I18n.hpp
    src/net/DnsCodec.hpp
    src/net/NetbiosName.hpp
    src/net/NeighborCache.hpp
    src/net/OuiDatabase.hpp
    src/net/ServiceProbe.hpp
    src/net/SsdpProbe.hpp
    src/net/LanDiscovery.hpp
    src/app/AuthController.hpp
    src/app/DeviceController.hpp
    src/app/AccountController.hpp
    src/app/LocalDeviceController.hpp
    src/app/NetworkInfoController.hpp
    src/app/NetworkScoreController.hpp
    src/app/DiagnosticsController.hpp
    src/app/SessionController.hpp
    src/app/AppEvent.hpp
    src/app/EventBus.hpp
    src/app/EventModel.hpp
    src/app/EventBridge.hpp
    src/app/LogController.hpp
    src/app/AppController.hpp
    src/app/LanDiscoveryController.hpp
    src/app/DeviceMergeController.hpp
    src/core/msvc_stdext_compat.hpp
)
if(WIN32)
    list(APPEND APP_SOURCES src/platform/TrayController.cpp)
    list(APPEND APP_HEADERS src/platform/TrayController.hpp)
endif()

qt_add_executable(gdei-auth-client WIN32 MACOSX_BUNDLE ${APP_SOURCES} ${APP_HEADERS})

target_include_directories(gdei-auth-client PRIVATE src)

# ---- 应用图标 / Application icons ----
# Windows: 多尺寸 ico 经资源脚本编译进 exe。
if(WIN32)
    target_sources(gdei-auth-client PRIVATE packaging/windows/app.rc)
endif()
# macOS: bundle 图标名；app.icns 由 packaging/macos/deploy.sh 从
# assets/app.iconset 用 iconutil 生成并放入 Contents/Resources。
if(APPLE)
    set_target_properties(gdei-auth-client PROPERTIES
        MACOSX_BUNDLE_ICON_FILE app.icns
        MACOSX_BUNDLE_SHORT_VERSION_STRING "${PROJECT_VERSION}"
        MACOSX_BUNDLE_BUNDLE_VERSION "${PROJECT_VERSION}")
endif()

# ---- QML 模块 / QML module ----
qt_add_qml_module(gdei-auth-client
    URI GdeiConnect
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/pages/LoginPage.qml
        qml/pages/OverviewPage.qml
        qml/pages/DevicesPage.qml
        qml/pages/DiscoverPage.qml
        qml/pages/MinePage.qml
        qml/pages/SettingsPage.qml
        qml/pages/AdvancedSettingsPage.qml
        qml/pages/EventLogPage.qml
        qml/pages/LogPage.qml
        qml/pages/AboutPage.qml
        qml/pages/RemoteDevicesPage.qml
        qml/pages/DiagnosticsPage.qml
        qml/pages/LanDiscoveryPage.qml
        qml/pages/DeviceDetailPage.qml
        qml/theme/Theme.qml
        qml/components/BaseCard.qml
        qml/components/ListGroup.qml
        qml/components/ListRow.qml
        qml/components/SectionHeader.qml
        qml/components/StatusListCard.qml
        qml/components/BaseButton.qml
        qml/components/BaseTextField.qml
        qml/components/BaseSwitch.qml
        qml/components/BaseComboBox.qml
        qml/components/BaseCollapseGroup.qml
        qml/components/BaseBadge.qml
        qml/components/Banner.qml
        qml/components/BaseSkeleton.qml
        qml/components/DiagnosticToolCard.qml
        qml/components/LangSelector.qml
        qml/components/ThemeSelector.qml
        qml/components/DeviceItem.qml
        qml/components/DevicePanel.qml
        qml/components/DeviceCard.qml
        qml/components/LogPanel.qml
        qml/components/Icon.qml
        qml/components/BrandIcon.qml
        qml/components/AppDialog.qml
        qml/components/SettingRow.qml
        qml/components/PageScaffold.qml
        qml/components/AppTabBar.qml
        qml/components/AppTabButton.qml
        qml/components/NavEntryRow.qml
        qml/components/TextLink.qml
        qml/components/IconGrid.qml
        qml/components/StatStrip.qml
        qml/components/KeyValueRow.qml
        qml/components/AvatarBlock.qml
        qml/components/LocalDeviceEditor.qml
        qml/components/NetworkInfoCard.qml
        qml/components/LocalProfilesCard.qml
        qml/components/ToastHost.qml
        qml/components/EventListItem.qml
        qml/components/UnreadBadge.qml
        qml/MainMobile.qml
        qml/desktop/components/ActivityRow.qml
        qml/desktop/components/AppCheck.qml
        qml/desktop/components/AppConfirm.qml
        qml/desktop/components/AppInput.qml
        qml/desktop/components/AppSelect.qml
        qml/desktop/components/AppSidebar.qml
        qml/desktop/components/AppStatusbar.qml
        qml/desktop/components/AppTopbar.qml
        qml/desktop/components/Badge.qml
        qml/desktop/components/Btn.qml
        qml/desktop/components/Card.qml
        qml/desktop/components/CommandPalette.qml
        qml/desktop/components/CommandRow.qml
        qml/desktop/components/DeviceCard.qml
        qml/desktop/components/EmptyState.qml
        qml/desktop/components/FontSetup.qml
        qml/desktop/components/Icon.qml
        qml/desktop/components/IconBtn.qml
        qml/desktop/components/InfoRow.qml
        qml/desktop/components/NavItem.qml
        qml/desktop/components/PageHead.qml
        qml/desktop/components/SectionHead.qml
        qml/desktop/components/SegmentedTabs.qml
        qml/desktop/components/SettingRow.qml
        qml/desktop/components/SettingsCard.qml
        qml/desktop/components/StatusPill.qml
        qml/desktop/components/TextLink.qml
        qml/desktop/components/Toast.qml
        qml/desktop/components/Toggle.qml
        qml/desktop/components/Txt.qml
        qml/desktop/screens/AccountPage.qml
        qml/desktop/screens/AppShell.qml
        qml/desktop/screens/DeviceDetailPage.qml
        qml/desktop/screens/DevicesPage.qml
        qml/desktop/screens/DiagnosticsPage.qml
        qml/desktop/screens/DiscoverPage.qml
        qml/desktop/screens/HomePage.qml
        qml/desktop/screens/LoginPage.qml
        qml/desktop/screens/LogsPage.qml
        qml/desktop/screens/SettingsPage.qml
        qml/desktop/screens/TroubleshootingPage.qml
        qml/desktop/state/AppState.qml
        qml/desktop/theme/Theme.qml
        qml/desktop/theme/qmldir
        qml/desktop/state/qmldir
        qml/desktop/icons/activity.svg
        qml/desktop/icons/auto.svg
        qml/desktop/icons/bell.svg
        qml/desktop/icons/check.svg
        qml/desktop/icons/chevronDown.svg
        qml/desktop/icons/chevronLeft.svg
        qml/desktop/icons/chevronRight.svg
        qml/desktop/icons/clock.svg
        qml/desktop/icons/download.svg
        qml/desktop/icons/ethernet.svg
        qml/desktop/icons/eye.svg
        qml/desktop/icons/grid.svg
        qml/desktop/icons/help.svg
        qml/desktop/icons/info.svg
        qml/desktop/icons/laptop.svg
        qml/desktop/icons/lock.svg
        qml/desktop/icons/moon.svg
        qml/desktop/icons/phone.svg
        qml/desktop/icons/power.svg
        qml/desktop/icons/radar.svg
        qml/desktop/icons/refresh.svg
        qml/desktop/icons/search.svg
        qml/desktop/icons/settings.svg
        qml/desktop/icons/shield.svg
        qml/desktop/icons/sun.svg
        qml/desktop/icons/terminal.svg
        qml/desktop/icons/user.svg
        qml/desktop/icons/wifi.svg
        qml/desktop/icons/wifioff.svg
        qml/desktop/assets/app.png
    RESOURCES
        qml/icons/person.svg
        qml/icons/lock.svg
        qml/icons/globe.svg
        qml/icons/power.svg
        qml/icons/refresh.svg
        qml/icons/check.svg
        qml/icons/download.svg
        qml/icons/chevronDown.svg
        qml/icons/chevronLeft.svg
        qml/icons/chevronRight.svg
        qml/icons/home.svg
        qml/icons/wifi.svg
        qml/icons/wifiOff.svg
        qml/icons/trash.svg
        qml/icons/list.svg
        qml/icons/server.svg
        qml/icons/bolt.svg
        qml/icons/plus.svg
        qml/icons/info.svg
        qml/icons/clock.svg
        qml/icons/shield.svg
        qml/icons/ellipsis.svg
        qml/icons/xmark.svg
        qml/icons/slider.svg
        qml/icons/eye.svg
        qml/icons/eyeOff.svg
        qml/icons/trayOnline.svg
        qml/icons/trayOffline.svg
        qml/icons/bell.svg
        qml/icons/sun.svg
        qml/icons/cog.svg
        qml/icons/chart.svg
        qml/fonts/NotoSansSC-Regular.otf
        qml/fonts/NotoSansSC-Bold.otf
        qml/fonts/NotoSansTC-Regular.otf
        qml/fonts/NotoSansTC-Bold.otf
        qml/fonts/NotoSansJP-Regular.otf
        qml/fonts/NotoSansJP-Bold.otf
        qml/icons/app.png
        qml/icons/brand/windows.svg
        qml/icons/brand/macos.svg
        qml/icons/brand/android.svg
        qml/icons/brand/linux.svg
        qml/icons/brand/debian.svg
        qml/icons/brand/arch.svg
        qml/icons/brand/ubuntu.svg
)

target_link_libraries(gdei-auth-client PRIVATE
    Qt6::Core
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Network
    Qt6::Qml
    Qt6::Svg
    Qt6::Core5Compat
)

# ---- QML 编译产物 / QML compiled output ----
# 本项目大量通过 rootContext 对象 `app` 暴露 C++ 属性（i18n.lang、config.themeMode
# 等）。qmlcachegen 的 AOT 原生代码无法解析这类上下文对象，会把相关绑定跳过原生编译，
# 进而在部分路径上丢失对 langChanged / themeModeChanged 的重算，表现为切换语言不刷新、
# 跟随系统主题失效。这里关闭 AOT 原生代码生成，仅保留字节码缓存（解释执行），
# 让绑定回到 QML 引擎的常规依赖追踪；性能损失在本项目 UI 规模下可忽略。
# AOT native code cannot resolve context object `app`; keep bytecode-only so the
# QML engine tracks lang/theme property dependencies normally.
set_target_properties(gdei-auth-client PROPERTIES
    QT_QMLCACHEGEN_ARGUMENTS "--only-bytecode")

# ---- Platform secure-storage libraries ----
# Windows DPAPI (Crypt32) / macOS Keychain (Security framework).
# Windows 另需 iphlpapi：NetworkInfoController 用 GetIpNetTable 读取邻接表获取网关 MAC。
if(WIN32)
    target_link_libraries(gdei-auth-client PRIVATE crypt32 iphlpapi Qt6::Widgets)
elseif(APPLE)
    target_link_libraries(gdei-auth-client PRIVATE "-framework Security")
endif()

# ---- MSVC: force-include the stdext iterator polyfill ----
# New MSVC toolsets removed stdext::make_checked_array_iterator; Qt 6.5 still
# references it on MSVC, so pull in the compat header before any Qt header.
if(MSVC)
    target_compile_options(gdei-auth-client PRIVATE
        "/FI${CMAKE_CURRENT_SOURCE_DIR}/src/core/msvc_stdext_compat.hpp"
        /utf-8)
elseif(MINGW)
    target_compile_options(gdei-auth-client PRIVATE
        -finput-charset=UTF-8 -fexec-charset=UTF-8)
endif()

# ---- Android 包与自适应配置 / Android package and rotation support ----
if(ANDROID)
    set_target_properties(gdei-auth-client PROPERTIES
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
        QT_ANDROID_PACKAGE_NAME "org.gdei.connect"
        QT_ANDROID_MIN_SDK_VERSION 28
        QT_ANDROID_TARGET_SDK_VERSION 35
        QT_ANDROID_VERSION_CODE 4
        QT_ANDROID_VERSION_NAME "0.3.6")
endif()

# ---- Qt 运行时部署 / Qt runtime deployment ----
# 注意：不要在 POST_BUILD 阶段对编译树内的 exe 直接跑 windeployqt。那样会把
# Qt DLL / 插件 / QML 模块倾倒进 out-of-source 编译目录，污染后续编译器子进程
# 的 DLL 加载（MinGW g++ 子进程会在该目录加载到不符版本 DLL 而静默退出）。
# 运行时捆绑统一交给打包阶段：packaging/windows/deploy.ps1 先把 exe 复制到
# 暂存目录，再对暂存副本执行 windeployqt，编译树保持干净。
# NOTE: do NOT run windeployqt against the in-tree exe in POST_BUILD. That dumps Qt
# DLLs/plugins/QML into the out-of-source build dir and breaks later compiler
# subprocess DLL resolution (MinGW g++ silently exits when loading mismatched DLLs
# from that cwd). Bundling is deferred to packaging/windows/deploy.ps1, which copies
# the exe to a staging dir and runs windeployqt on that staging copy.

# CPack / `cmake --install` 路径的桌面部署（Windows / macOS / Linux 通用）。
# Android 由 apk target 调用 androiddeployqt，不支持此桌面部署函数。
set(_gc_deploy_script "")
# 该宏的参数集合随 Qt 版本变化：6.4 旧宏不接受 OUTPUT_SCRIPT，6.5 尚不识别
# MACOS_BUNDLE_POST_PROCESSING；且生成的脚本只在 cpack/install 阶段使用，CI 的
# Configure/Build 并不依赖。旧版 Qt 直接跳过，运行时部署交由各平台 packaging/ 脚本。
# Qt 6.12 移除了 qt_generate_deploy_qml_app_script，这里按旧宏的实现手工拼出等价
# 部署脚本：先部署 QML 导入模块，再交给部署工具收编框架、插件与运行时依赖。
if(COMMAND qt_generate_deploy_qml_app_script AND NOT ANDROID
   AND QT_VERSION_MAJOR EQUAL 6 AND QT_VERSION_MINOR GREATER_EQUAL 5)
    qt_generate_deploy_qml_app_script(
        TARGET gdei-auth-client
        OUTPUT_SCRIPT _gc_deploy_script)
elseif(COMMAND qt_generate_deploy_script AND NOT ANDROID)
    if(APPLE)
        set(_gc_deploy_content [=[
qt6_deploy_qml_imports(TARGET gdei-auth-client PLUGINS_FOUND _gc_qml_plugins)
# 部分 Qt 安装（如 Homebrew）用软链提供 qmldir / QML 插件，直接复制会留下
# 悬空链接；部署框架前按 qtpaths 查询到的安装目录解引用，保证 .app 自包含。
execute_process(COMMAND "\${__QT_DEPLOY_TARGET_QT_PATHS_PATH}" --query QT_INSTALL_QML
    OUTPUT_VARIABLE _gc_qml_root OUTPUT_STRIP_TRAILING_WHITESPACE)
execute_process(COMMAND "\${__QT_DEPLOY_TARGET_QT_PATHS_PATH}" --query QT_INSTALL_PLUGINS
    OUTPUT_VARIABLE _gc_plugins_root OUTPUT_STRIP_TRAILING_WHITESPACE)
set(_gc_bundle "\${QT_DEPLOY_PREFIX}/gdei-auth-client.app")
file(GLOB_RECURSE _gc_qml_all LIST_DIRECTORIES false "\${_gc_qml_root}/*")
file(GLOB_RECURSE _gc_files LIST_DIRECTORIES false
    "\${_gc_bundle}/Contents/Resources/qml/*"
    "\${_gc_bundle}/Contents/PlugIns/*")
foreach(_gc_file IN LISTS _gc_files)
    # 解引用所有软链，而不只是当前已悬空的那些：Homebrew 的 QML 插件软链
    # 在本机能解析、换一台没有 Qt 的机器就会断，且 codesign --deep 也不接受
    # 指向包外的可执行文件。 / Dereference every symlink, not only dangling
    # ones. A link that resolves here still breaks on a clean Mac.
    if(NOT IS_SYMLINK "\${_gc_file}")
        continue()
    endif()
    set(_gc_source "")
    file(RELATIVE_PATH _gc_qml_rel "\${_gc_bundle}/Contents/Resources/qml" "\${_gc_file}")
    file(RELATIVE_PATH _gc_plugin_rel "\${_gc_bundle}/Contents/PlugIns" "\${_gc_file}")
    if(NOT _gc_qml_rel MATCHES "^[.][.]")
        set(_gc_source "\${_gc_qml_root}/\${_gc_qml_rel}")
    elseif(NOT _gc_plugin_rel MATCHES "^[.][.]")
        set(_gc_source "\${_gc_plugins_root}/\${_gc_plugin_rel}")
        if(NOT EXISTS "\${_gc_source}")
            get_filename_component(_gc_name "\${_gc_file}" NAME)
            foreach(_gc_candidate IN LISTS _gc_qml_all)
                get_filename_component(_gc_candidate_name "\${_gc_candidate}" NAME)
                if(_gc_candidate_name STREQUAL "\${_gc_name}")
                    set(_gc_source "\${_gc_candidate}")
                    break()
                endif()
            endforeach()
        endif()
    endif()
    if(_gc_source AND EXISTS "\${_gc_source}")
        get_filename_component(_gc_dir "\${_gc_file}" DIRECTORY)
        file(REMOVE "\${_gc_file}")
        file(COPY "\${_gc_source}" DESTINATION "\${_gc_dir}" FOLLOW_SYMLINK_CHAIN)
    endif()
endforeach()
# macdeployqt 收到相对 .app 路径时会在部分步骤用错工作目录，插件复制/签名
# 全部报错却仍以 0 退出；统一转成绝对路径，避免依赖调用方 cwd。
# Pass absolute paths. With a relative bundle path macdeployqt can silently
# fail to copy/sign plugins while still exiting 0.
set(_gc_qml_plugins_abs "")
foreach(_gc_plugin IN LISTS _gc_qml_plugins)
    if(IS_ABSOLUTE "\${_gc_plugin}")
        list(APPEND _gc_qml_plugins_abs "\${_gc_plugin}")
    else()
        list(APPEND _gc_qml_plugins_abs "\${QT_DEPLOY_PREFIX}/\${_gc_plugin}")
    endif()
endforeach()
qt6_deploy_runtime_dependencies(
    EXECUTABLE "\${_gc_bundle}"
    ADDITIONAL_MODULES \${_gc_qml_plugins_abs}
)
# macdeployqt/strip/install_name_tool 会改写 Mach-O，令原 ad-hoc 签名失效；
# arm64 macOS 在首次缺页时直接 SIGKILL（Code Signature Invalid），表现为
# 登录后第一次 HTTPS 请求闪退。部署完成后必须整体重签并验证。
# Re-sign after deployment. Otherwise arm64 macOS kills the app on the first
# page-in of a modified binary (observed as a crash on the first HTTPS request).
execute_process(
    COMMAND /usr/bin/codesign --force --deep --sign - "\${_gc_bundle}"
    RESULT_VARIABLE _gc_codesign_result
    ERROR_VARIABLE _gc_codesign_error)
if(NOT _gc_codesign_result EQUAL 0)
    message(FATAL_ERROR "codesign failed for \${_gc_bundle}: \${_gc_codesign_error}")
endif()
file(GLOB _gc_tls_backends LIST_DIRECTORIES false
    "\${_gc_bundle}/Contents/PlugIns/tls/libq*backend.dylib")
if(NOT _gc_tls_backends)
    message(FATAL_ERROR
        "Qt deployment incomplete: no TLS backend under \${_gc_bundle}/Contents/PlugIns/tls")
endif()
if(NOT EXISTS "\${_gc_bundle}/Contents/PlugIns/platforms/libqcocoa.dylib")
    message(FATAL_ERROR
        "Qt deployment incomplete: missing Cocoa platform plugin in \${_gc_bundle}")
endif()
execute_process(
    COMMAND /usr/bin/codesign --verify --deep --strict "\${_gc_bundle}"
    RESULT_VARIABLE _gc_verify_result
    ERROR_VARIABLE _gc_verify_error)
if(NOT _gc_verify_result EQUAL 0)
    message(FATAL_ERROR "codesign verification failed for \${_gc_bundle}: \${_gc_verify_error}")
endif()
]=])
    else()
        set(_gc_deploy_content [=[
qt6_deploy_qml_imports(TARGET gdei-auth-client PLUGINS_FOUND _gc_qml_plugins)
qt6_deploy_runtime_dependencies(
    EXECUTABLE $<TARGET_FILE:gdei-auth-client>
    ADDITIONAL_MODULES \${_gc_qml_plugins}
    GENERATE_QT_CONF
)]=])
    endif()
    qt_generate_deploy_script(
        TARGET gdei-auth-client
        NAME qml_app_deploy
        OUTPUT_SCRIPT _gc_deploy_script
        CONTENT "${_gc_deploy_content}")
endif()

# ---- 安装 / Install ----
install(TARGETS gdei-auth-client
    BUNDLE DESTINATION .
    RUNTIME DESTINATION bin
    LIBRARY DESTINATION lib
)
# OCR 侧车脚本随 macOS .app 一起分发。
# Bundle the OCR sidecar script into the macOS .app.
if(APPLE)
    # 应用图标：assets/app.iconset → app.icns → .app/Contents/Resources。
    # 缺失时 Finder/Dock 只能显示通用图标。
    # App icon: assets/app.iconset → app.icns → .app/Contents/Resources.
    # Without it Finder/Dock fall back to the generic application icon.
    file(GLOB _gc_iconset_files CONFIGURE_DEPENDS
        "${CMAKE_CURRENT_SOURCE_DIR}/assets/app.iconset/*.png")
    if(_gc_iconset_files)
        set(_gc_icns "${CMAKE_CURRENT_BINARY_DIR}/app.icns")
        add_custom_command(
            OUTPUT "${_gc_icns}"
            COMMAND iconutil -c icns "${CMAKE_CURRENT_SOURCE_DIR}/assets/app.iconset"
                    -o "${_gc_icns}"
            DEPENDS ${_gc_iconset_files}
            COMMENT "Generating app.icns"
            VERBATIM)
        add_custom_target(gdei_app_icon ALL DEPENDS "${_gc_icns}")
        add_dependencies(gdei-auth-client gdei_app_icon)
        install(FILES "${_gc_icns}"
            DESTINATION "gdei-auth-client.app/Contents/Resources")
    else()
        message(WARNING "assets/app.iconset not found; .app will have no icon.")
    endif()
    install(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/scripts/python/"
        DESTINATION "gdei-auth-client.app/Contents/scripts/python")
    # 独立 Python + ddddocr 运行时由 scripts/provision-ocr-runtime-macos.sh 准备。
    # The standalone Python + ddddocr runtime is provisioned by
    # scripts/provision-ocr-runtime-macos.sh.
    set(GDEI_OCR_RUNTIME_DIR "${CMAKE_CURRENT_SOURCE_DIR}/artifacts/macos/ocr-runtime"
        CACHE PATH "Standalone Python runtime bundled for the OCR sidecar")
    if(EXISTS "${GDEI_OCR_RUNTIME_DIR}/bin/python3")
        install(DIRECTORY "${GDEI_OCR_RUNTIME_DIR}/"
            DESTINATION "gdei-auth-client.app/Contents/Resources/python"
            USE_SOURCE_PERMISSIONS)
    else()
        message(WARNING
            "OCR runtime not provisioned at ${GDEI_OCR_RUNTIME_DIR}; "
            "the app will fall back to a local Python installation.")
    endif()
endif()
if(_gc_deploy_script)
    install(SCRIPT "${_gc_deploy_script}")
endif()

# ---- 打包 / Packaging (deb / rpm / Arch tar.zst / macOS dmg / Windows exe) ----
set(CPACK_PACKAGE_NAME "gdei-auth-client")
set(CPACK_PACKAGE_VERSION "0.3.6")
set(CPACK_PACKAGE_VENDOR "GDEI")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "GDEI Network Client, campus network auto-authentication")
set(CPACK_PACKAGE_CONTACT "liang1481624299 <liang1481624299@users.noreply.github.com>")
set(CPACK_DEBIAN_PACKAGE_MAINTAINER "liang1481624299 <liang1481624299@users.noreply.github.com>")
set(CPACK_RESOURCE_FILE_LICENSE "${CMAKE_CURRENT_SOURCE_DIR}/LICENSE")

if(WIN32)
    set(CPACK_GENERATOR "NSIS")
elseif(APPLE)
    set(CPACK_GENERATOR "DragNDrop")
elseif(UNIX)
    # Debian / RPM / 压缩包；Arch pkg.tar.zst 由打包脚本基于 tar 产物生成。
    set(CPACK_GENERATOR "DEB;RPM;TGZ")
    set(CPACK_DEBIAN_PACKAGE_SHLIBDEPS ON)
    # RPM 侧需显式声明许可证与分组，否则 cpack -G RPM 会告警甚至拒绝出包。
    set(CPACK_RPM_PACKAGE_LICENSE "LGPL-3.0-or-later")
    set(CPACK_RPM_PACKAGE_GROUP "Applications/Network")
    set(CPACK_RPM_PACKAGE_URL "https://github.com/liang1481624299/gdei-auth-client")
endif()

include(CPack)
