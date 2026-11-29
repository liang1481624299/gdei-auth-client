import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "../components"

// 设备页（规范 6.2）—— 单层「全部设备」列表：门户在线设备 × 内网发现 × 本地台账 三源合并。
// 登录、验证码、刷新、点击进入详情全部在本页完成，不再跳到「远程设备」子页。
// Devices page — a single-level "all devices" list merging portal, LAN discovery and
// the local ledger. Sign-in, captcha, refresh and navigation to the detail live here;
// there is no second-level portal page any more.
PageScaffold {
    id: page
    Theme { id: th }

    // 点击设备条目 → 请求打开设备详情页。
    signal openDeviceRequested(var device)

    title: "devices.pageTitle"
    subtitle: "devices.pageSubtitle"
    showBack: false
    contentMaxWidth: th.dp(720)

    function localized(key) { return app.i18n.localize(key); }

    // 进入页面即对齐门户会话：已认证则补拉一次列表，未认证则后台静默登录。
    // Sync the portal session on entry: refresh when authenticated, silent sign-in otherwise.
    onVisibleChanged: {
        if (!visible)
            return;
        if (app.portalDevices.authenticated) {
            if (app.portalDevices.devices.length === 0)
                app.portalDevices.refreshDevices();
        } else {
            app.portalDevices.startSilentLogin();
        }
    }

    // 设备面板承载全部状态：静默登录进度、手输验证码、只读列表与刷新。
    // The panel owns every state: silent progress, manual captcha, list and refresh.
    DevicePanel {
        Layout.fillWidth: true
        onDeviceClicked: page.openDeviceRequested(device)
    }

    // 合并来源说明：名字从哪来、为什么离线设备也有名字。
    // Merge hint: where the names come from and why offline devices still have one.
    QQC.Label {
        text: page.localized("devices.mergeHint")
        color: th.muted
        font.pixelSize: th.fontCaption
        wrapMode: Text.Wrap
        Layout.fillWidth: true
        visible: app.portalDevices.authenticated
    }
}
