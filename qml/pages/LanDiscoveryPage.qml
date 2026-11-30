import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../components"
import "../theme"

// 内网发现页 / LAN discovery page.
// 只展示 C++ 引擎的真实结果：名称取不到即为「未知」；未通过本客户端身份通道自报的
// 设备标记为「非可信节点」，不可用于 P2P 传输或共享访问。
// Only real engine results are shown: missing names render as "unknown"; devices that
// never presented our identity payload are flagged as untrusted and cannot join transfers.
PageScaffold {
    id: root
    Theme { id: th }

    title: "lanDiscovery.title"
    subtitle: "lanDiscovery.subtitle"
    showBack: true
    contentMaxWidth: th.dp(720)

    function localized(key) { return app.i18n.localize(key); }

    readonly property var lnd: app.lanDiscovery
    // 列表选中项（按 IP 记忆，列表刷新后仍然跟随）。
    // Selected row, memorised by IP so it survives list refreshes.
    property string selectedIp: ""
    readonly property var selectedDevice: {
        var list = root.lnd ? root.lnd.devices : [];
        for (var i = 0; i < list.length; ++i) {
            if (list[i].ip === root.selectedIp)
                return list[i];
        }
        return null;
    }

    // ── 运行状态 / Run state ──
    BaseCard {
        Layout.fillWidth: true
        title: root.localized("lanDiscovery.stateTitle")

        actions: Component {
            BaseBadge {
                text: root.lnd && root.lnd.running
                      ? root.localized("lanDiscovery.stateRunning")
                      : root.localized("lanDiscovery.stateIdle")
                tint: root.lnd && root.lnd.running ? th.success : th.muted
            }
        }

        StatStrip {
            Layout.fillWidth: true
            model: [
                { value: String(root.lnd ? root.lnd.totalCount : 0),
                  label: root.localized("lanDiscovery.statTotal") },
                { value: String(root.lnd ? root.lnd.trustedCount : 0),
                  label: root.localized("lanDiscovery.statTrusted"),
                  tint: th.success },
                { value: String(root.lnd ? root.lnd.untrustedCount : 0),
                  label: root.localized("lanDiscovery.statUntrusted"),
                  tint: th.warning }
            ]
        }

        QQC.Label {
            Layout.fillWidth: true
            text: root.localized("lanDiscovery.stateHint")
            color: th.secondaryLabel
            font.pixelSize: th.fontFootnote
            wrapMode: Text.WordWrap
        }

        // 认证前 DNS(53) 通道状态：不可用时仍可在认证后的二层 LAN 内发现。
        // Pre-auth DNS(53) channel state; without it discovery still works post-auth.
        RowLayout {
            Layout.fillWidth: true
            spacing: th.sp2

            BaseBadge {
                text: root.localized("lanDiscovery.channelPortal") + " · "
                      + (root.lnd && root.lnd.portalChannelActive
                         ? root.localized("lanDiscovery.channelOn")
                         : root.localized("lanDiscovery.channelOff"))
                tint: root.lnd && root.lnd.portalChannelActive ? th.primary : th.muted
            }

            QQC.Label {
                Layout.fillWidth: true
                text: root.lnd ? root.lnd.portalChannelError : ""
                visible: text.length > 0
                color: th.secondaryLabel
                font.pixelSize: th.fontCaption
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: th.sp4

            QQC.Label {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.lnd ? (root.localized("lanDiscovery.localAddress") + " "
                                  + root.lnd.localAddress) : ""
                color: th.secondaryLabel
                font.pixelSize: th.fontCaption
                wrapMode: Text.WordWrap
            }

            BaseButton {
                Layout.fillWidth: true
                text: root.lnd && root.lnd.running
                      ? root.localized("lanDiscovery.stop")
                      : root.localized("lanDiscovery.start")
                type: root.lnd && root.lnd.running ? "secondary" : "primary"
                leadingIcon: root.lnd && root.lnd.running ? "xmark" : "refresh"
                onClicked: root.lnd.toggle()
            }
        }

        // 本机昵称：随身份广播出去，同网段同学与「设备」页都会用这个名字。
        // Local nickname, broadcast with the identity and reused on the Devices tab.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: th.sp4

            BaseTextField {
                id: nickField
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                placeholderText: root.localized("lanDiscovery.nicknameHint")
                text: app.config.discoverNickname
                onAccepted: app.config.discoverNickname = text
            }

            BaseButton {
                Layout.fillWidth: true
                text: root.localized("lanDiscovery.nicknameSave")
                type: "secondary"
                enabled: nickField.text.length > 0
                onClicked: app.config.discoverNickname = nickField.text
            }
        }
    }

    // ── 非可信节点说明 / Untrusted node notice ──
    Rectangle {
        Layout.fillWidth: true
        visible: root.lnd && root.lnd.untrustedCount > 0
        implicitHeight: noticeRow.implicitHeight + th.sp6 * 2
        radius: th.radiusCard
        color: th.warningFill
        border.width: 1
        border.color: th.fill(th.warning, th.isDark ? 0.28 : 0.18)

        RowLayout {
            id: noticeRow
            anchors.fill: parent
            anchors.margins: th.sp6
            spacing: th.sp3

            Icon { name: "shield"; iconSize: th.dp(16); tint: th.warning }

            QQC.Label {
                Layout.fillWidth: true
                text: root.localized("lanDiscovery.untrustedHint")
                color: th.text
                font.pixelSize: th.fontFootnote
                wrapMode: Text.WordWrap
            }
        }
    }

    // ── 设备列表 / Device list ──
    BaseCard {
        Layout.fillWidth: true
        title: root.localized("lanDiscovery.listTitle")
        subtitle: root.localized("lanDiscovery.listSubtitle")

        // 筛选按钮在窄屏下换行排列，不挤在卡片标题右侧。
        // Filter chips wrap onto their own row on narrow widths.
        Flow {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: th.sp2

            Repeater {
                model: [
                    { mode: 0, key: "lanDiscovery.filterAll" },
                    { mode: 1, key: "lanDiscovery.filterTrusted" },
                    { mode: 2, key: "lanDiscovery.filterUntrusted" }
                ]

                delegate: BaseButton {
                    required property var modelData
                    text: root.localized(modelData.key)
                    type: root.lnd && root.lnd.filterMode === modelData.mode
                          ? "primary" : "secondary"
                    implicitHeight: th.dp(30)
                    onClicked: root.lnd.filterMode = modelData.mode
                }
            }
        }

        QQC.Label {
            Layout.fillWidth: true
            visible: !root.lnd || root.lnd.devices.length === 0
            text: root.localized("lanDiscovery.empty")
            color: th.secondaryLabel
            font.pixelSize: th.fontFootnote
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: root.lnd ? root.lnd.devices : []

            delegate: Rectangle {
                id: rowItem
                required property var modelData
                required property int index

                Layout.fillWidth: true
                implicitHeight: contentRow.implicitHeight + th.sp4 * 2
                radius: th.radiusControl
                color: (hoverHandler.hovered || root.selectedIp === rowItem.modelData.ip)
                       ? th.secondaryBg : "transparent"
                border.width: 1
                border.color: root.selectedIp === rowItem.modelData.ip ? th.primary : th.separator

                HoverHandler { id: hoverHandler }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectedIp = rowItem.modelData.ip
                }

                RowLayout {
                    id: contentRow
                    anchors.fill: parent
                    anchors.leftMargin: th.sp4
                    anchors.rightMargin: th.sp4
                    anchors.topMargin: th.sp4
                    anchors.bottomMargin: th.sp4
                    spacing: th.sp3

                    // 图标方块：可信节点用主色，非可信用灰。
                    Rectangle {
                        implicitWidth: th.dp(32)
                        implicitHeight: th.dp(32)
                        Layout.preferredWidth: th.dp(32)
                        Layout.preferredHeight: th.dp(32)
                        radius: th.radiusControl
                        color: rowItem.modelData.trusted ? th.primaryFill : th.grayFill
                        Layout.alignment: Qt.AlignVCenter

                        Icon {
                            anchors.centerIn: parent
                            name: rowItem.modelData.self ? "home" : "server"
                            iconSize: th.dp(16)
                            tint: rowItem.modelData.trusted ? th.primary : th.muted
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 0

                        QQC.Label {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: rowItem.modelData.hasName ? rowItem.modelData.name
                                  : root.localized("lanDiscovery.nameUnknown")
                            color: rowItem.modelData.hasName ? th.textPrimary : th.secondaryLabel
                            font.pixelSize: th.fontBody
                            font.weight: th.weightSemibold
                            elide: Text.ElideRight
                        }

                        QQC.Label {
                            Layout.fillWidth: true
                            text: rowItem.modelData.ip
                                  + (rowItem.modelData.mac.length > 0
                                     ? " · " + rowItem.modelData.mac : "")
                                  + (rowItem.modelData.vendor.length > 0
                                     ? " · " + rowItem.modelData.vendor
                                     : " · " + root.localized("lanDiscovery.vendorUnknown"))
                            color: th.secondaryLabel
                            font.pixelSize: th.fontCaption
                            elide: Text.ElideRight
                        }

                        QQC.Label {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: rowItem.modelData.portsText
                            color: th.tertiaryLabel
                            font.pixelSize: th.fontCaption
                            elide: Text.ElideRight
                        }

                        QQC.Label {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: rowItem.modelData.sources.length > 0
                                  ? root.localized("lanDiscovery.sourcePrefix") + " "
                                    + rowItem.modelData.sources
                                  : ""
                            color: th.tertiaryLabel
                            font.pixelSize: th.fontCaption
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        spacing: th.sp2
                        Layout.minimumWidth: 0
                        Layout.alignment: Qt.AlignVCenter

                        BaseBadge {
                            visible: rowItem.modelData.self
                            text: root.localized("lanDiscovery.selfBadge")
                            tint: th.primary
                        }

                        BaseBadge {
                            visible: rowItem.modelData.accountOwned && !rowItem.modelData.self
                            text: root.localized("lanDiscovery.accountOwned")
                            tint: th.primary
                        }

                        BaseBadge {
                            text: rowItem.modelData.trusted
                                  ? root.localized("lanDiscovery.trustedBadge")
                                  : root.localized("lanDiscovery.untrustedBadge")
                            tint: rowItem.modelData.trusted ? th.success : th.warning
                        }
                    }
                }
            }
        }
    }

    // ── 选中设备详情 / Selected device detail ──
    BaseCard {
        Layout.fillWidth: true
        visible: root.selectedDevice !== null
        title: root.localized("lanDiscovery.detailTitle")
        subtitle: root.selectedDevice
                  ? (root.selectedDevice.hasName
                     ? root.selectedDevice.name
                     : root.localized("lanDiscovery.nameUnknown"))
                    + " · " + root.selectedDevice.ip
                  : ""

        // 名称/IP/MAC 之外的全部已采集字段，逐项列出（空值统一显示「—」）。
        // Every collected field beyond name/IP/MAC; empty values render as a dash.
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.vendor")
            value: root.selectedDevice
                   ? (root.selectedDevice.vendor.length > 0 ? root.selectedDevice.vendor
                                                           : root.localized("lanDiscovery.vendorUnknown"))
                   : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.osGuess")
            value: root.selectedDevice ? root.selectedDevice.osGuess : ""
        }
        // 以下字段只在本 App 节点自报时才有值 / Only present when a GDEI peer reports them.
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.peerOs")
            value: root.selectedDevice ? root.selectedDevice.peerOs : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.peerArch")
            value: root.selectedDevice ? root.selectedDevice.peerArch : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.appVersion")
            value: root.selectedDevice ? root.selectedDevice.appVersion : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.peerIfaces")
            value: root.selectedDevice ? root.selectedDevice.peerIfaces : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.peerMacs")
            value: root.selectedDevice ? root.selectedDevice.peerMacs : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.uptime")
            value: root.selectedDevice ? root.selectedDevice.uptimeText : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.capabilities")
            value: root.selectedDevice ? root.selectedDevice.capabilities : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.sshBanner")
            value: root.selectedDevice ? root.selectedDevice.sshBanner : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.gateway")
            value: root.selectedDevice && root.selectedDevice.isGateway
                   ? root.localized("lanDiscovery.yes") : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.macLabel")
            value: root.selectedDevice ? root.selectedDevice.mac : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.hostname")
            value: root.selectedDevice ? root.selectedDevice.hostname : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.nickname")
            value: root.selectedDevice ? root.selectedDevice.nickname : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.workgroup")
            value: root.selectedDevice ? root.selectedDevice.workgroup : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.nbNames")
            value: root.selectedDevice ? root.selectedDevice.nbNames : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.openPorts")
            value: root.selectedDevice ? root.selectedDevice.portsText : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.mdnsServices")
            value: root.selectedDevice ? root.selectedDevice.services : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.httpServer")
            value: root.selectedDevice ? root.selectedDevice.httpServer : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.httpTitle")
            value: root.selectedDevice ? root.selectedDevice.httpTitle : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.tlsCn")
            value: root.selectedDevice ? root.selectedDevice.tlsCn : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.ssdpModel")
            value: root.selectedDevice ? root.selectedDevice.ssdpModel : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.ssdpManufacturer")
            value: root.selectedDevice ? root.selectedDevice.ssdpManufacturer : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.ssdpServer")
            value: root.selectedDevice ? root.selectedDevice.ssdpServer : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.ssdpLocation")
            value: root.selectedDevice ? root.selectedDevice.ssdpLocation : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.deviceId")
            value: root.selectedDevice ? root.selectedDevice.deviceId : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.classId")
            value: root.selectedDevice ? root.selectedDevice.classId : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.sourceLabel")
            value: root.selectedDevice ? root.selectedDevice.sources : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.firstSeen")
            value: root.selectedDevice ? root.selectedDevice.firstSeen : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.lastSeen")
            value: root.selectedDevice ? root.selectedDevice.lastSeen : ""
        }
        KeyValueRow {
            Layout.fillWidth: true
            chevron: false
            label: root.localized("lanDiscovery.trustLabel")
            value: root.selectedDevice
                   ? (root.selectedDevice.trusted
                      ? root.localized("lanDiscovery.trustedValue")
                      : root.localized("lanDiscovery.untrustedValue"))
                   : ""
        }
    }
}

