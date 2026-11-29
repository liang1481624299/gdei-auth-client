import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "../components"

// 设备详情页 / Device detail page.
// 骨架对齐 Tailscale 设备详情：有后端数据的字段直接填充；门户与本地暂不产出的字段一律留占位。
PageScaffold {
    id: root
    readonly property Theme th: Theme {}

    // 从设备列表传入的设备对象（QVariantMap）。
    property var device: null

    showBack: true

    // 字段空值统一回退到「不可用」占位。
    function fallback(v) {
        return (v && String(v).length > 0) ? String(v) : app.i18n.dictionary["common.unavailable"];
    }
    function displayName() {
        var n = root.device && root.device.name;
        if (n && String(n).length > 0) return String(n);
        var t = root.device && root.device.deviceType;
        if (t && String(t).length > 0) return String(t);
        return app.i18n.dictionary["devices.unknownName"];
    }
    function online() { return root.device && root.device.category === "online"; }
    function lastSeenText() {
        return root.online() ? app.i18n.dictionary["detail.status.connected"]
                             : app.i18n.dictionary["detail.status.offline"];
    }

    // 分组小标题。/ Section caption.
    component SectionCaption: QQC.Label {
        color: th.tertiaryLabel
        font.pixelSize: th.fontCaption
        font.weight: th.weightSemibold
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }

    ColumnLayout {
        width: parent.width
        spacing: th.sp8

        // ===== 标题区：设备名 + 在线状态 + 占位操作按钮 =====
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

            QQC.Label {
                text: root.fallback(root.device ? root.device.ip : "")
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
            title: app.i18n.dictionary["detail.actions.title"]
            hoverable: false

            QQC.Label {
                text: app.i18n.dictionary["detail.actions.deferred"]
                color: th.secondaryLabel
                font.pixelSize: th.fontFootnote
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.topMargin: th.sp2
            }
        }

        // ===== 卡片：设备详情 Machine Details =====
        BaseCard {
            Layout.fillWidth: true
            title: app.i18n.dictionary["detail.title"]
            subtitle: app.i18n.dictionary["detail.subtitle"]
            hoverable: false

            KeyValueRow { label: app.i18n.dictionary["detail.field.tags"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            KeyValueRow { label: app.i18n.dictionary["detail.field.creator"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            KeyValueRow { label: app.i18n.dictionary["detail.field.machineName"]; value: root.displayName(); chevron: false }
            KeyValueRow { label: app.i18n.dictionary["detail.field.hostname"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            KeyValueRow {
                label: app.i18n.dictionary["detail.field.os"]
                value: root.fallback(root.device ? (root.device.os || root.device.deviceType) : "")
                chevron: false
            }
            KeyValueRow { label: app.i18n.dictionary["detail.field.version"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            KeyValueRow { label: app.i18n.dictionary["detail.field.id"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            KeyValueRow { label: app.i18n.dictionary["detail.field.nodeKey"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            KeyValueRow {
                label: app.i18n.dictionary["detail.field.created"]
                value: root.fallback(root.device ? root.device.startTime : "")
                chevron: false
            }
            KeyValueRow { label: app.i18n.dictionary["detail.field.lastSeen"]; value: root.lastSeenText(); chevron: false }
            KeyValueRow { label: app.i18n.dictionary["detail.field.keyExpiry"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            KeyValueRow { label: app.i18n.dictionary["detail.field.oauthClient"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
        }

        // ===== 卡片：属性 ATTRIBUTES（骨架，待后续后端填充）=====
        BaseCard {
            Layout.fillWidth: true
            hoverable: false

            ColumnLayout {
                width: parent.width
                spacing: th.sp4

                SectionCaption { text: app.i18n.dictionary["detail.group.attributes"] }
                KeyValueRow { label: app.i18n.dictionary["detail.attr.os"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.attr.osVersion"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.attr.autoUpdate"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.attr.release"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.attr.state"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.attr.version"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            }
        }

        // ===== 卡片：地址 ADDRESSES =====
        BaseCard {
            Layout.fillWidth: true
            hoverable: false

            ColumnLayout {
                width: parent.width
                spacing: th.sp4

                SectionCaption { text: app.i18n.dictionary["detail.group.addresses"] }
                KeyValueRow {
                    label: app.i18n.dictionary["detail.field.ipv4"]
                    value: root.fallback(root.device ? root.device.ip : "")
                    chevron: false
                }
                KeyValueRow { label: app.i18n.dictionary["detail.field.ipv6"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow {
                    label: app.i18n.dictionary["detail.field.mac"]
                    value: root.fallback(root.device ? root.device.mac : "")
                    chevron: false
                }
                KeyValueRow { label: app.i18n.dictionary["detail.field.endpoints"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            }
        }

        // ===== 卡片：客户端连通性 CLIENT CONNECTIVITY（骨架，待诊断模块填充）=====
        BaseCard {
            Layout.fillWidth: true
            hoverable: false

            ColumnLayout {
                width: parent.width
                spacing: th.sp4

                SectionCaption { text: app.i18n.dictionary["detail.group.connectivity"] }
                KeyValueRow { label: app.i18n.dictionary["detail.conn.ipv6"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.conn.udp"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.conn.upnp"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.conn.pcp"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
                KeyValueRow { label: app.i18n.dictionary["detail.conn.natPmp"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            }
        }

        // ===== 卡片：子网路由 Subnets =====
        BaseCard {
            Layout.fillWidth: true
            title: app.i18n.dictionary["detail.subnets.title"]
            subtitle: app.i18n.dictionary["detail.subnets.desc"]
            hoverable: false

            QQC.Label {
                text: app.i18n.dictionary["detail.subnets.empty"]
                color: th.tertiaryLabel
                font.pixelSize: th.fontFootnote
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.topMargin: th.sp2
            }
        }

        // ===== 卡片：路由设置 Routing Settings =====
        BaseCard {
            Layout.fillWidth: true
            title: app.i18n.dictionary["detail.routing.title"]
            subtitle: app.i18n.dictionary["detail.routing.desc"]
            hoverable: false

            KeyValueRow { label: app.i18n.dictionary["detail.routing.exitNode"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
            KeyValueRow { label: app.i18n.dictionary["detail.routing.apps"]; value: app.i18n.dictionary["common.unavailable"]; chevron: false }
        }

        // ===== 卡片：设备状态 Device Postures =====
        BaseCard {
            Layout.fillWidth: true
            title: app.i18n.dictionary["detail.postures.title"]
            subtitle: app.i18n.dictionary["detail.postures.desc"]
            hoverable: false

            QQC.Label {
                text: app.i18n.dictionary["detail.postures.empty"]
                color: th.tertiaryLabel
                font.pixelSize: th.fontFootnote
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.topMargin: th.sp2
            }
        }

        // ===== 卡片：本机服务端口 Endpoints（表格骨架）=====
        BaseCard {
            Layout.fillWidth: true
            hoverable: false

            ColumnLayout {
                width: parent.width
                spacing: th.sp4

                RowLayout {
                    spacing: th.sp3
                    Layout.fillWidth: true
                    QQC.Label {
                        text: app.i18n.dictionary["detail.endpoints.title"]
                        color: th.text
                        font.weight: th.weightSemibold
                        font.pixelSize: th.fontHeadline
                        Layout.fillWidth: true
                    }
                    BaseBadge {
                        text: "Alpha"
                        tint: th.warning
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
                QQC.Label {
                    text: app.i18n.dictionary["detail.endpoints.desc"]
                    color: th.secondaryLabel
                    font.pixelSize: th.fontFootnote
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                // 表头骨架 / Table header skeleton.
                RowLayout {
                    spacing: th.sp4
                    Layout.fillWidth: true
                    QQC.Label {
                        text: app.i18n.dictionary["detail.endpoints.col.endpoint"]
                        color: th.tertiaryLabel
                        font.pixelSize: th.fontFootnote
                        Layout.fillWidth: true
                    }
                    QQC.Label {
                        text: app.i18n.dictionary["detail.endpoints.col.type"]
                        color: th.tertiaryLabel
                        font.pixelSize: th.fontFootnote
                        Layout.preferredWidth: th.dp(96)
                        Layout.alignment: Qt.AlignRight
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: th.separator
                }
                QQC.Label {
                    text: app.i18n.dictionary["detail.endpoints.empty"]
                    color: th.tertiaryLabel
                    font.pixelSize: th.fontFootnote
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                    Layout.topMargin: th.sp4
                }
            }
        }
    }
}
