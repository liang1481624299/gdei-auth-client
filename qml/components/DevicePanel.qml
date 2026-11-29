import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

BaseCard {
    id: panelRoot
    readonly property Theme th: Theme {}

    property string codeText: ""
    // 验证码表单是否展开：未登录时先展示占位态，点击「连接/登录」后再展开验证码。
    property bool showCaptcha: false
    // 静默握手已放弃（failSilent），进入「门户暂时连不上」失败卡片态。
    property bool silentFailed: false
    // 重试冷却剩余秒数：失败后 10 秒内重试按钮置灰并倒计时。
    property int cooldownSec: 0
    readonly property bool compact: width < th.compactBreakpoint
    hoverable: false

    // 点击设备条目，请求打开详情页。
    signal deviceClicked(var device)

    // 进入已认证态时回到首屏：收起验证码表单与失败卡片。
    Connections {
        target: app.portalDevices
        function onAuthenticatedChanged() {
            if (app.portalDevices.authenticated) {
                panelRoot.showCaptcha = false;
                panelRoot.silentFailed = false;
                panelRoot.cooldownSec = 0;
            }
        }
        // 静默链路由活动转为静止且仍未认证、已降级人工：判定为一次握手失败，
        // 展示失败卡片并启动 10 秒重试冷却；连续失败次数只入事件记录，不上界面。
        // Silent chain went inactive while still signed out and degraded to manual:
        // show the failure card and start the 10s retry cooldown; failure counts are
        // recorded to the event log only, never surfaced in the UI.
        function onSilentActiveChanged() {
            if (!app.portalDevices.silentActive && !app.portalDevices.authenticated
                && app.portalDevices.needsManual) {
                panelRoot.silentFailed = true;
                panelRoot.cooldownSec = 10;
            }
        }
    }

    // 验证码 OCR：静默链路由 DeviceController 自行编排识别与提交；
    // 本面板只在降级到手动态时送侧车识别并回填，避免对同一验证码重复推理。
    // Silent chain is orchestrated by DeviceController; this panel recognizes and
    // prefills only in manual fallback, so one captcha is not inferred twice.
    Connections {
        target: app.portalDevices
        function onCaptchaImageChanged() {
            if (app.portalDevices.captchaImage.length > 0 && !app.portalDevices.silentActive)
                app.ocr.recognize("device", app.portalDevices.captchaImage)
        }
    }
    Connections {
        target: app.ocr
        function onRecognized(requestId, text, error) {
            if (requestId === "device" && error === "" && text.length > 0
                && !app.portalDevices.silentActive)
                panelRoot.codeText = text
        }
    }

    Timer {
        id: cooldownTimer
        interval: 1000
        repeat: true
        running: panelRoot.cooldownSec > 0
        onTriggered: {
            if (panelRoot.cooldownSec > 0)
                panelRoot.cooldownSec--;
        }
    }

    function retrySilent() {
        panelRoot.codeText = "";
        panelRoot.cooldownSec = 10;
        app.portalDevices.startSilentLogin();
    }

    // 验证码登录表单：失败卡片与首次占位态共用，避免两套表单各自漂移。
    // Captcha form shared by the failure card and the first-visit placeholder.
    component CaptchaForm: ColumnLayout {
        spacing: th.sp4
        Layout.fillWidth: true

        GridLayout {
            columns: panelRoot.compact ? 1 : 2
            columnSpacing: th.sp5
            rowSpacing: th.sp5
            Layout.fillWidth: true

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: panelRoot.compact ? -1 : th.dp(120)
                Layout.preferredHeight: th.dp(52)
                Layout.maximumWidth: panelRoot.compact ? Infinity : th.dp(140)
                radius: th.radiusSmall
                color: th.captchaSurface
                border.width: 1
                border.color: th.separator
                clip: true
                Accessible.name: (app.i18n.dictionary["devices.code"])

                Image {
                    anchors.fill: parent
                    anchors.margins: 3
                    fillMode: Image.PreserveAspectFit
                    source: app.portalDevices.captchaImage
                    smooth: true
                    asynchronous: true
                }
            }

            BaseTextField {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                placeholderText: (app.i18n.dictionary["devices.code"])
                text: panelRoot.codeText
                onEdited: panelRoot.codeText = text
                onAccepted: app.portalDevices.loginWithCode(panelRoot.codeText)
            }
        }

        BaseButton {
            text: (app.i18n.dictionary["devices.login"])
            type: "primary"
            leadingIcon: "power"
            busy: app.portalDevices.busy
            interactive: !app.portalDevices.busy
            Layout.fillWidth: true
            onClicked: {
                app.portalDevices.loginWithCode(panelRoot.codeText);
                panelRoot.codeText = "";
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: th.sp6

        ColumnLayout {
            spacing: th.sp4
            Layout.fillWidth: true

            // 明文门户提示：自助门户为 HTTP，口令仅可逆编码，非加密传输。
            RowLayout {
                spacing: th.sp2
                Layout.fillWidth: true
                Icon { name: "shield"; iconSize: th.dp(14); tint: th.warning; Layout.alignment: Qt.AlignTop }
                QQC.Label {
                    text: (app.i18n.dictionary["portal.plaintextWarning"])
                    color: th.secondaryLabel
                    font.pixelSize: th.fontFootnote
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
            }

            RowLayout {
                spacing: th.sp4
                Layout.fillWidth: true
                Icon { name: "server"; iconSize: th.dp(18); tint: th.primary; Layout.alignment: Qt.AlignVCenter }
                QQC.Label {
                    text: (app.i18n.dictionary["devices.title"])
                    color: th.text
                    font.weight: th.weightSemibold
                    font.pixelSize: th.fontHeadline
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            RowLayout {
                spacing: th.sp4
                visible: app.portalDevices.authenticated
                Layout.fillWidth: true

                // 设备页只保留「刷新列表」这一个动作。
                // 退出登录属于账号会话，不放在设备列表上。
                BaseButton {
                    text: (app.i18n.dictionary["devices.refresh"])
                    type: "secondary"
                    leadingIcon: "refresh"
                    busy: app.portalDevices.busy
                    interactive: !app.portalDevices.busy
                    Layout.fillWidth: true
                    onClicked: app.portalDevices.refreshDevices()
                }
            }
        }

        // ===== 静默登录进度态 =====
        // 后台自动拉码→识别→提交：只给进度骨架与提示，不展开手输表单；
        // 静默放弃后才回到下方失败卡片或占位手输态。
        ColumnLayout {
            spacing: th.sp4
            visible: !app.portalDevices.authenticated && app.portalDevices.silentActive
            Layout.fillWidth: true
            Layout.topMargin: th.sp6
            BaseSkeleton { Layout.fillWidth: true; Layout.preferredHeight: th.dp(88) }
            BaseSkeleton { Layout.fillWidth: true; Layout.preferredHeight: th.dp(88) }
            QQC.Label {
                text: (app.i18n.dictionary["devices.silentLogin"])
                color: th.secondaryLabel
                font.pixelSize: th.fontFootnote
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
        }

        // ===== 握手失败态（Q6）：门户暂时连不上，可手动重试 =====
        // 失败只影响门户绑定设备的展示，不影响本机已通过的认证与保活。
        ColumnLayout {
            spacing: th.sp5
            visible: !app.portalDevices.authenticated && !app.portalDevices.silentActive
                     && panelRoot.silentFailed
            Layout.fillWidth: true
            Layout.topMargin: th.sp6

            ColumnLayout {
                spacing: th.sp5
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter

                Item { Layout.preferredHeight: th.sp6 }

                Icon {
                    name: "wifiOff"
                    iconSize: th.dp(40)
                    tint: th.warning
                    Layout.alignment: Qt.AlignHCenter
                }

                QQC.Label {
                    text: (app.i18n.dictionary["devices.portalUnreachable.title"])
                    color: th.textPrimary
                    font.weight: th.weightSemibold
                    font.pixelSize: th.fontHeadline
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                QQC.Label {
                    text: (app.i18n.dictionary["devices.portalUnreachable.body"])
                    color: th.secondaryLabel
                    font.pixelSize: th.fontFootnote
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                    Layout.preferredWidth: th.dp(300)
                }

                BaseButton {
                    text: panelRoot.cooldownSec > 0
                          ? (app.i18n.dictionary["devices.retryCooldown"]).arg(panelRoot.cooldownSec)
                          : app.i18n.dictionary["action.retry"]
                    type: "primary"
                    leadingIcon: "refresh"
                    busy: app.portalDevices.busy
                    interactive: !app.portalDevices.busy && panelRoot.cooldownSec === 0
                    Layout.fillWidth: true
                    Layout.preferredWidth: th.dp(300)
                    Layout.alignment: Qt.AlignHCenter
                    onClicked: panelRoot.retrySilent()
                }

                QQC.Label {
                    text: (app.i18n.dictionary["devices.portalUnreachable.hint"])
                    color: th.tertiaryLabel
                    font.pixelSize: th.fontFootnote
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                BaseButton {
                    text: (app.i18n.dictionary["devices.manualCaptcha"])
                    type: "ghost"
                    interactive: !app.portalDevices.busy
                    Layout.fillWidth: true
                    Layout.preferredWidth: th.dp(300)
                    Layout.alignment: Qt.AlignHCenter
                    onClicked: {
                        panelRoot.showCaptcha = !panelRoot.showCaptcha;
                        if (panelRoot.showCaptcha)
                            app.portalDevices.fetchCaptcha();
                    }
                }
            }

            CaptchaForm {
                visible: panelRoot.showCaptcha
            }
        }

        // ===== 首次占位态（对齐 Tailscale "Not connected"）=====
        // 未认证、静默链路未在跑且尚未发生失败：先居中展示电源图标、标题、说明与连接按钮，
        // 点击连接后再展开验证码登录区；认证通过后才展示设备列表。
        ColumnLayout {
            spacing: th.sp5
            visible: !app.portalDevices.authenticated && !app.portalDevices.silentActive
                     && !panelRoot.silentFailed
            Layout.fillWidth: true
            Layout.topMargin: th.sp6

            ColumnLayout {
                spacing: th.sp5
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter

                Item { Layout.preferredHeight: th.sp6 }

                Icon {
                    name: "power"
                    iconSize: th.dp(40)
                    tint: th.tertiaryLabel
                    Layout.alignment: Qt.AlignHCenter
                }

                QQC.Label {
                    text: (app.i18n.dictionary["devices.notConnected.title"])
                    color: th.textPrimary
                    font.weight: th.weightSemibold
                    font.pixelSize: th.fontHeadline
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                QQC.Label {
                    text: (app.i18n.dictionary["devices.notConnected.hint"])
                    color: th.secondaryLabel
                    font.pixelSize: th.fontFootnote
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                    Layout.preferredWidth: th.dp(300)
                }

                BaseButton {
                    text: (app.i18n.dictionary["devices.login"])
                    type: "primary"
                    leadingIcon: "power"
                    busy: app.portalDevices.busy
                    interactive: !app.portalDevices.busy
                    Layout.fillWidth: true
                    Layout.preferredWidth: th.dp(300)
                    Layout.alignment: Qt.AlignHCenter
                    onClicked: {
                        panelRoot.showCaptcha = true;
                        app.portalDevices.fetchCaptcha();
                    }
                }
            }

            CaptchaForm {
                visible: panelRoot.showCaptcha
            }
        }

        // 单一滚动上下文：列表不再自己滚，直接撑开高度交给页面滚。
        // 避免「先在卡片里滚、滚到底页面才动」的双层滚动。
        ListView {
            id: deviceList
            visible: app.portalDevices.authenticated
            clip: true
            spacing: th.sp4
            model: app.deviceMerge.devices
            interactive: false
            boundsBehavior: Flickable.StopAtBounds
            Layout.fillWidth: true
            Layout.preferredHeight: count === 0 ? 120 : contentHeight

            delegate: DeviceItem {
                required property var modelData
                width: deviceList.width
                device: modelData
                onClicked: panelRoot.deviceClicked(device)
            }

            QQC.Label {
                anchors.centerIn: parent
                width: parent.width - th.sp8
                text: (app.i18n.dictionary["devices.empty"])
                color: th.tertiaryLabel
                font.pixelSize: th.fontSubhead
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                visible: deviceList.count === 0
            }
        }

        QQC.Label {
            text: app.portalDevices.lastMessage
            color: th.muted
            font.pixelSize: th.fontFootnote
            wrapMode: Text.WrapAnywhere
            visible: text.length > 0
            Layout.fillWidth: true
        }

        RowLayout {
            spacing: th.sp4
            visible: app.portalDevices.authenticated
            Layout.fillWidth: true

            Rectangle {
                Layout.preferredWidth: th.dp(24)
                Layout.preferredHeight: th.dp(24)
                Layout.alignment: Qt.AlignTop
                radius: th.dp(12)
                color: th.orangeFill
                Icon { name: "info"; iconSize: th.dp(14); tint: th.warning; anchors.centerIn: parent }
            }
            QQC.Label {
                text: (app.i18n.dictionary["devices.unsupported"])
                color: th.muted
                font.pixelSize: th.fontFootnote
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
            }
        }
    }
}
