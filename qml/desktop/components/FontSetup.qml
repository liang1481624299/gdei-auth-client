import QtQuick
import "../theme"

// FontSetup.qml — 内置中文字体注册 / Bundled CJK font registration.
// 使用项目已打包的 Noto Sans SC（SIL OFL），缺失时静默退回系统字体。
Item {
    id: root

    // 与 main.cpp 的 qrc 前缀一致：:/GdeiConnect/qml/fonts/
    FontLoader {
        source: "qrc:/GdeiConnect/qml/fonts/NotoSansSC-Regular.otf"
        onStatusChanged: {
            if (status === FontLoader.Ready)
                Theme.preferredFont = name
        }
    }

    // 独立加载（不经过 qrc）时的相对路径回退
    FontLoader {
        source: Qt.resolvedUrl("../../fonts/NotoSansSC-Regular.otf")
        onStatusChanged: {
            if (status === FontLoader.Ready && Theme.preferredFont.length === 0)
                Theme.preferredFont = name
        }
    }
}
