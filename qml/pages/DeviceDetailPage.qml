import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "../components"

// 设备详情页 / Device detail page.
// 只展示门户 × 内网发现合并行真实携带的字段；空值行整行隐藏，
// 不保留本机引擎从不产出的 Tailscale 骨架占位（标签 / 公钥 / 子网路由 / 退出节点等）。
// Shows only fields actually carried by the merged portal/LAN row; empty rows are hidden.
PageScaffold {
    id: root
    readonly property Theme th: Theme {}

    // 从设备列表传入的设备对象（QVariantMap）。
    property var device: null

    showBack: true

    function dict(key) { return app.i18n.dictionary[key]; }

    // 取值统一转字符串；undefined / null 视为空。
    function val(k) {
        var v = root.device ? root.device[k] : "";
        return (v !== undefined && v !== null) ? String(v) : "";
    }
    function has(k) { return root.val(k).length > 0; }

    function displayName() {
        if (root.has("name")) return root.val("name");
        if (root.has("deviceType")) return root.val("deviceType");
        return root.dict("devices.unknownName");
    }
    function online() { return root.device && root.device.category === "online"; }

    function categoryKey(cat) {
        if (cat === "history") return "devices.cat.history";
        if (cat === "bound") return "devices.cat.bound";
        return "devices.cat.online";
    }
    function categoryTint(cat) {
        if (cat === "history") return th.muted;
        if (cat === "bound") return th.primary;
        return th.success;
    }
    function sourceKey(src) {
        if (src === "lan") return "devices.nameFromLan";
        if (src === "history") return "devices.nameFromHistory";
        if (src === "portal") return "devices.nameFromPortal";
        return "";
    }
    // 门户摘要：在线状态 / 失联状态 / 服务名，取非空项以「 · 」拼接。
    function statusSummary() {
        var parts = [root.val("authStatus"), root.val("lostStatus"), root.val("service")];
        return parts.filter(function(s) { return s && s.length > 0; }).join(" · ");
    }

    ColumnLayout {
        width: parent.width
        spacing: th.sp8

        // ===== 标题区：在线圆点 + 名称 + 类别 / 归属徽章 + 地址 =====
        ColumnLayout {
            spacing: th.sp3
            Layout.fillWidth: true

            RowLayout {
                spacing: th.sp3
                Layout.fillWidth: true

                Rectangle {
                    Layout.preferredWidth: th.dp(10)
                    Layout.preferredHeight: th.dp(10)
                    Layout.alignment: Qt.AlignVCenter
                    radius: width / 2
                    color: root.online() ? th.success : th.tertiaryLabel
                }
                QQC.Label {
                    text: root.displayName()
                    color: th.textPrimary
                    font.weight: th.weightBold
                    font.pixelSize: th.fontTitle3
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            RowLayout {
                spacing: th.sp2
                Layout.fillWidth: true

                BaseBadge {
                    visible: root.device && String(root.device.category).length > 0
                    text: root.dict(root.categoryKey(root.device.category))
                    tint: root.categoryTint(root.device.category)
                }
                BaseBadge {
                    visible: root.device && root.device.accountOwned === true
                    text: root.dict("lanDiscovery.accountOwned")
                    tint: th.primary
                }
                BaseBadge {
                    visible: root.device && root.device.verified === true
                    text: root.dict("lanDiscovery.trustedBadge")
                    tint: th.success
                }
            }

            QQC.Label {
                visible: root.has("ip")
                text: root.val("ip")
                color: th.secondaryLabel
                font.pixelSize: th.fontSubhead
                wrapMode: Text.WrapAnywhere
                Layout.fillWidth: true
            }
        }

        // ===== 设备管理操作（四类操作待后端控制接口接入）=====
        // 踢下线 / 删绑定 / 吊销 P2P / 组合操作的确认流程见 D18；后端未暴露对应
        // invokable 前不写悬空按钮，仅以说明卡占位。
        BaseCard {
            Layout.fillWidth: true
            title: root.dict("detail.actions.title")
            hoverable: false

            QQC.Label {
                text: root.dict("detail.actions.deferred")
                color: th.secondaryLabel
                font.pixelSize: th.fontFootnote
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.topMargin: th.sp2
            }
        }

        // ===== 设备信息：仅列出当前可获取的字段 =====
        BaseCard {
            Layout.fillWidth: true
            title: root.dict("detail.title")
            subtitle: root.dict("detail.subtitle")
            hoverable: false

            KeyValueRow {
                visible: root.has("mac")
                label: root.dict("lanDiscovery.macLabel")
                value: root.val("mac")
                chevron: false
            }
            KeyValueRow {
                visible: root.has("hostname")
                label: root.dict("lanDiscovery.hostname")
                value: root.val("hostname")
                chevron: false
            }
            KeyValueRow {
                visible: root.has("vendor")
                label: root.dict("lanDiscovery.vendor")
                value: root.val("vendor")
                chevron: false
            }
            KeyValueRow {
                visible: root.has("deviceType")
                label: root.dict("detail.field.os")
                value: root.val("deviceType")
                chevron: false
            }
            KeyValueRow {
                visible: root.has("peerOs")
                label: root.dict("lanDiscovery.peerOs")
                value: root.val("peerOs")
                chevron: false
            }
            KeyValueRow {
                visible: root.has("osGuess")
                label: root.dict("lanDiscovery.osGuess")
                value: root.val("osGuess")
                chevron: false
            }
            KeyValueRow {
                visible: root.has("duration")
                label: root.dict("label.duration")
                value: root.val("duration")
                chevron: false
            }
            KeyValueRow {
                visible: root.statusSummary().length > 0
                label: root.dict("label.status")
                value: root.statusSummary()
                chevron: false
            }
            KeyValueRow {
                visible: root.has("lastSeen")
                label: root.dict("lanDiscovery.lastSeen")
                value: root.val("lastSeen")
                chevron: false
            }
            KeyValueRow {
                visible: root.sourceKey(root.val("nameSource")).length > 0
                label: root.dict("lanDiscovery.sourceLabel")
                value: root.dict(root.sourceKey(root.val("nameSource")))
                chevron: false
            }
            KeyValueRow {
                visible: root.device && root.device.verified !== undefined
                label: root.dict("lanDiscovery.trustLabel")
                value: root.device.verified === true
                       ? root.dict("lanDiscovery.trustedValue")
                       : root.dict("lanDiscovery.untrustedValue")
                chevron: false
            }
        }
    }
}
