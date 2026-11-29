import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "../components"

// 发现页 / Discover —— 模块 C 三层发现 + 工具集（D17 / D19）。
// 三层：我的设备（同账号 P2P 身份）、其他 APP 用户（可信对端）、局域网裸设备（非可信）。
// 权限档位（同班 / 全校 / 隐身）与陌生设备扫描开关后端尚未暴露，本轮不悬空绑定，
// 仅在空态说明里标注；诊断、内网发现作为工具入口放在页面底部。
// Discover: three-layer LAN discovery plus tool entries. Permission tiers and the
// unknown-device scan toggle are deferred until the backend exposes them.
PageScaffold {
    id: root
    Theme { id: th }

    signal openDiagnosticsRequested()
    signal openLanDiscoveryRequested()

    title: "nav.discover"
    subtitle: "discover.subtitle"
    showBack: false
    contentMaxWidth: th.dp(720)

    function localized(key) { return app.i18n.localize(key); }

    function peers() { return app.lanDiscovery ? app.lanDiscovery.devices : []; }
    function filtered(pred) {
        var out = [];
        var list = root.peers();
        for (var i = 0; i < list.length; ++i) {
            if (pred(list[i]))
                out.push(list[i]);
        }
        return out;
    }

    // 我的设备：可信对端且账号指纹归属本机。
    readonly property var myDevices: root.filtered(function(d) {
        return d.trusted && d.accountOwned && !d.self;
    })
    // 其他 APP 用户：可信对端但不属于本机账号。
    readonly property var appUsers: root.filtered(function(d) {
        return d.trusted && !d.accountOwned && !d.self;
    })
    // 局域网裸设备：未经本客户端身份通道自报的设备。
    readonly property var bareDevices: root.filtered(function(d) {
        return !d.trusted && !d.self;
    })

    // 单台发现节点行（只读展示，详情在内网发现工具页）。
    component PeerRow: Rectangle {
        required property var modelData
        Layout.fillWidth: true
        implicitHeight: contentRow.implicitHeight + th.sp4 * 2
        radius: th.radiusControl
        color: "transparent"
        border.width: 1
        border.color: th.separator

        RowLayout {
            id: contentRow
            anchors.fill: parent
            anchors.leftMargin: th.sp4
            anchors.rightMargin: th.sp4
            anchors.topMargin: th.sp4
            anchors.bottomMargin: th.sp4
            spacing: th.sp3

            Rectangle {
                Layout.preferredWidth: th.dp(32)
                Layout.preferredHeight: th.dp(32)
                Layout.alignment: Qt.AlignVCenter
                radius: th.radiusControl
                color: modelData.trusted ? th.primaryFill : th.grayFill

                Icon {
                    anchors.centerIn: parent
                    name: modelData.trusted ? "person" : "server"
                    iconSize: th.dp(16)
                    tint: modelData.trusted ? th.primary : th.muted
                }
            }

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Layout.minimumWidth: 0

                QQC.Label {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: modelData.hasName ? modelData.name
                          : root.localized("lanDiscovery.nameUnknown")
                    color: modelData.hasName ? th.textPrimary : th.secondaryLabel
                    font.pixelSize: th.fontBody
                    font.weight: th.weightSemibold
                    elide: Text.ElideRight
                    wrapMode: Text.Wrap
                }

                QQC.Label {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: modelData.ip
                          + (modelData.mac.length > 0 ? " · " + modelData.mac : "")
                          + (modelData.vendor.length > 0
                             ? " · " + modelData.vendor
                             : " · " + root.localized("lanDiscovery.vendorUnknown"))
                    color: th.secondaryLabel
                    font.pixelSize: th.fontCaption
                    elide: Text.ElideRight
                    wrapMode: Text.Wrap
                }
            }

            RowLayout {
                spacing: th.sp2
                Layout.alignment: Qt.AlignVCenter

                BaseBadge {
                    visible: modelData.accountOwned
                    text: root.localized("lanDiscovery.accountOwned")
                    tint: th.primary
                }
                BaseBadge {
                    text: modelData.trusted
                          ? root.localized("lanDiscovery.trustedBadge")
                          : root.localized("lanDiscovery.untrustedBadge")
                    tint: modelData.trusted ? th.success : th.warning
                }
            }
        }
    }

    // 三层分组卡片：标题 + 计数徽标 + 节点行 / 空态。
    component GroupCard: BaseCard {
        Layout.fillWidth: true
        property string titleKey: ""
        property var modelList: []
        property string emptyTitleKey: ""
        property string emptyHintKey: ""
        title: root.localized(titleKey)

        actions: Component {
            BaseBadge {
                text: String(modelList.length)
                tint: th.muted
            }
        }

        Repeater {
            model: modelList
            delegate: PeerRow {}
        }

        ColumnLayout {
            spacing: th.sp2
            Layout.fillWidth: true
            visible: modelList.length === 0

            QQC.Label {
                text: root.localized(emptyTitleKey)
                color: th.secondaryLabel
                font.pixelSize: th.fontBody
                font.weight: th.weightMedium
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
            QQC.Label {
                visible: emptyHintKey.length > 0
                text: root.localized(emptyHintKey)
                color: th.tertiaryLabel
                font.pixelSize: th.fontFootnote
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
        }
    }

    ColumnLayout {
        spacing: th.sp6
        Layout.fillWidth: true

        GroupCard {
            titleKey: "discover.group.myDevices"
            modelList: root.myDevices
            emptyTitleKey: "discover.empty.myDevicesTitle"
        }

        GroupCard {
            titleKey: "discover.group.appUsers"
            modelList: root.appUsers
            emptyTitleKey: "discover.empty.appUsersTitle"
            emptyHintKey: "discover.empty.appUsersHint"
        }

        GroupCard {
            titleKey: "discover.group.bare"
            modelList: root.bareDevices
            emptyTitleKey: "discover.empty.bareTitle"
            emptyHintKey: "discover.empty.bareHint"
        }

        // ── 工具区 ──
        BaseCard {
            Layout.fillWidth: true
            title: root.localized("discover.toolsGroup")

            NavEntryRow {
                title: root.localized("lanDiscovery.title")
                subtitle: root.localized("lanDiscovery.entrySubtitle")
                iconName: "server"
                onClicked: root.openLanDiscoveryRequested()
            }

            NavEntryRow {
                title: root.localized("diagnostics.title")
                subtitle: root.localized("diagnostics.subtitle")
                iconName: "bolt"
                onClicked: root.openDiagnosticsRequested()
            }
        }
    }
}
