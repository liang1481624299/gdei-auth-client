import QtQuick
import "../theme"
import "../state"
import "../components"

// DiscoverPage.qml — 内网发现 / LAN discovery.
// 对应 design/desktop/discover.html；节点、计数与开关全部来自 LanDiscoveryController。
AppShell {
    id: root

    current: "discover"
    pageTitle: "内网发现"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    readonly property bool hasBackend: typeof app !== "undefined" && app !== null
    readonly property var nodes: root.hasBackend ? app.lanDiscovery.devices : []
    readonly property int totalCount: root.hasBackend ? app.lanDiscovery.totalCount : 0
    readonly property int trustedCount: root.hasBackend ? app.lanDiscovery.trustedCount : 0
    readonly property int untrustedCount: root.hasBackend ? app.lanDiscovery.untrustedCount : 0
    readonly property bool running: root.hasBackend && app.lanDiscovery.running

    function nameOf(node) {
        var name = String(node.name || "").trim()
        if (name.length > 0 && name !== "未知") return name
        name = String(node.hostname || "").trim()
        return name.length > 0 ? name : "未知设备"
    }

    function detailOf(node) {
        var parts = []
        var values = [node.peerOs, node.model, node.vendor, node.osGuess]
        for (var i = 0; i < values.length; ++i) {
            var value = String(values[i] || "").trim()
            if (value.length > 0 && parts.indexOf(value) < 0)
                parts.push(value)
        }
        if (parts.length === 0) {
            var sources = String(node.sources || "").trim()
            if (sources.length > 0) parts.push(sources)
        }
        return parts.length > 0 ? parts.join(" · ") : "仅地址可见"
    }

    function noteOf(node) {
        var lastSeen = String(node.lastSeen || "").trim()
        var state = node.online ? "在线" : "离线"
        return lastSeen.length > 0 ? state + " · " + lastSeen : state
    }

    function iconOf(node) {
        var text = String(node.peerOs || "") + String(node.model || "")
                 + String(node.osGuess || "")
        return /iPhone|iPad|iOS|Android|手机|移动/i.test(text) ? "phone" : "laptop"
    }

    function openNode(node) {
        AppState.selectedDeviceIp = String(node.ip || "")
        AppState.selectedDeviceMac = String(node.mac || "")
        root.navigationRequested("device-detail")
    }

    function saveNickname(value) {
        if (!root.hasBackend) return
        app.lanDiscovery.setNickname(value)
        app.config.discoverNickname = value
        toast.flash("昵称已更新")
    }

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "内网发现"
            subtitle: "发现同一校园二层局域网内已认证的客户端节点。"

            Btn {
                label: "重新扫描"
                iconName: "refresh"
                onClicked: {
                    if (!root.hasBackend) return
                    app.lanDiscovery.restart()
                    toast.flash("正在重新扫描…")
                }
            }
            Btn {
                label: root.running ? "停止发现" : "开始发现"
                iconName: "radar"
                variant: root.running ? "default" : "primary"
                onClicked: {
                    if (root.hasBackend)
                        app.lanDiscovery.toggle()
                }
            }
        }
    }

    Item { width: 1; height: 22 }

    Row {
        width: parent.width
        spacing: 16

        // ---- 左栏 ----
        Column {
            width: parent.width - 326
            spacing: 16

            // 已发现节点
            Rectangle {
                width: parent.width
                height: nodesColumn.implicitHeight
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: nodesColumn
                    width: parent.width

                    Item {
                        width: parent.width
                        height: 46

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: Theme.line
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Txt { text: "已发现节点"; size: Theme.textBase; weight: Font.DemiBold }
                            Txt {
                                text: "· " + root.totalCount
                                size: Theme.textXs
                                tone: "muted"
                            }
                        }

                        SegmentedTabs {
                            anchors.right: parent.right
                            anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            items: ["全部", "可信", "非可信"]
                            currentIndex: root.hasBackend ? app.lanDiscovery.filterMode : 0
                            implicitHeight: 30
                            height: 30
                            onSelected: function (index) {
                                if (root.hasBackend)
                                    app.lanDiscovery.filterMode = index
                            }
                        }
                    }

                    Repeater {
                        model: root.nodes.length > 0
                               ? root.nodes
                               : [{ ip: "", name: "", online: false, trusted: false }]

                        delegate: Item {
                            width: nodesColumn.width
                            height: 62

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: index === root.nodes.length - 1 ? 0 : 1
                                color: Theme.line
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: nodeHover.containsMouse && root.nodes.length > 0
                                       ? Theme.rowHover : "transparent"
                                z: -1
                            }

                            MouseArea {
                                id: nodeHover
                                anchors.fill: parent
                                enabled: root.nodes.length > 0
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openNode(modelData)
                            }

                            Rectangle {
                                id: nodeIcon
                                x: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 34
                                height: 34
                                radius: 9
                                color: modelData.trusted ? Theme.brandSoft : Theme.surface2

                                Icon {
                                    anchors.centerIn: parent
                                    name: root.nodes.length > 0 ? root.iconOf(modelData) : "radar"
                                    iconSize: 18
                                    tint: modelData.trusted ? Theme.brand : Theme.muted
                                }
                            }

                            Column {
                                anchors.left: nodeIcon.right
                                anchors.leftMargin: 12
                                anchors.right: nodeMeta.left
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Txt {
                                    width: parent.width
                                    text: root.nodes.length > 0
                                          ? root.nameOf(modelData)
                                          : "尚未发现节点"
                                    size: Theme.textSm
                                    weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                                Txt {
                                    width: parent.width
                                    text: root.nodes.length > 0
                                          ? root.detailOf(modelData)
                                          : (root.running ? "正在等待同网段节点广播…"
                                                          : "打开上方开关开始发现")
                                    size: Theme.textXs
                                    tone: "muted"
                                    elide: Text.ElideRight
                                }
                            }

                            Column {
                                id: nodeMeta
                                anchors.right: nodeBadge.left
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Txt {
                                    anchors.right: parent.right
                                    text: root.nodes.length > 0 ? modelData.ip : ""
                                    size: Theme.textXs
                                    weight: Font.Medium
                                }
                                Txt {
                                    anchors.right: parent.right
                                    text: root.nodes.length > 0 ? root.noteOf(modelData) : ""
                                    size: Theme.textXs
                                    tone: "muted"
                                }
                            }

                            Badge {
                                id: nodeBadge
                                anchors.right: detailLink.left
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                visible: root.nodes.length > 0
                                label: modelData.self ? "本机"
                                     : modelData.trusted ? "可信" : "非可信"
                                variant: modelData.self || modelData.trusted
                                         ? "success" : "neutral"
                            }

                            TextLink {
                                id: detailLink
                                anchors.right: parent.right
                                anchors.rightMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                visible: root.nodes.length > 0
                                label: "详情 →"
                                onClicked: root.openNode(modelData)
                            }
                        }
                    }
                }
            }

            // 发现与可见性
            SettingsCard {
                width: parent.width
                title: "发现与可见性"
                subtitle: "所有权限仅在本机生效，不会向其他节点发送账号信息。"

                SettingRow {
                    width: parent.width
                    title: "启用内网发现"
                    detail: "上线后自动广播心跳，并接收同网段节点的心跳。"

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: root.running
                        autoToggle: false
                        onUserClicked: {
                            if (root.hasBackend)
                                app.lanDiscovery.toggle()
                        }
                    }
                }

                SettingRow {
                    width: parent.width
                    title: "本机昵称"
                    detail: "其他节点在内网发现中看到的名字。"
                    controlWidth: 240

                    AppInput {
                        id: nicknameInput
                        anchors.fill: parent
                        text: root.hasBackend ? app.lanDiscovery.nickname : ""
                        placeholderText: "最多 32 个字符"
                        onEditingFinished: root.saveNickname(text)
                    }
                }

                SettingRow {
                    width: parent.width
                    title: "账号指纹"
                    detail: "用于把同账号设备标记为「我的设备」；需保存校园网密码后生成，不上传口令。"
                    controlWidth: 100

                    Badge {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: root.hasBackend && app.lanDiscovery.accountTagReady
                               ? "已就绪" : "不可用"
                        variant: root.hasBackend && app.lanDiscovery.accountTagReady
                                 ? "success" : "neutral"
                    }
                }

                SettingRow {
                    width: parent.width
                    title: "可见范围"
                    detail: "始终限制在校内二层局域网，不扫描公网、不使用中继。"
                    controlWidth: 110
                    last: true

                    Badge {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: "仅校内 LAN"
                        variant: "blue"
                    }
                }
            }
        }

        // ---- 右栏 ----
        Column {
            width: 310
            spacing: 16

            Rectangle {
                width: parent.width
                height: serviceColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: serviceColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 24

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "发现服务"; size: Theme.textSm; weight: Font.DemiBold }
                        StatusPill {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            label: root.running ? "运行中" : "已停止"
                            variant: root.running ? "success" : "neutral"
                        }
                    }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow { width: parent.width; label: "发现节点";   value: root.totalCount + " 个" }
                        InfoRow { width: parent.width; label: "可信节点";   value: root.trustedCount + " 个" }
                        InfoRow { width: parent.width; label: "非可信节点"; value: root.untrustedCount + " 个" }
                        InfoRow {
                            width: parent.width
                            label: "心跳间隔"
                            value: root.hasBackend ? app.lanDiscovery.heartbeatIntervalSec + " 秒" : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "离线清理"
                            value: root.hasBackend ? app.lanDiscovery.deviceTimeoutSec + " 秒" : "—"
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: boundaryColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: boundaryColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 18

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "网络边界"; size: Theme.textSm; weight: Font.DemiBold }
                        Badge {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            label: root.hasBackend && app.network.routeBound
                                   ? "校园网出口" : "默认出站网卡"
                            variant: root.hasBackend && app.network.routeBound
                                     ? "blue" : "neutral"
                        }
                    }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow {
                            width: parent.width
                            label: "当前网卡"
                            value: root.hasBackend && app.network.interfaceName.length > 0
                                   ? app.network.interfaceName : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "本地地址"
                            value: root.hasBackend && app.network.sourceIp.length > 0
                                   ? app.network.sourceIp + " / " + app.network.netmask : "—"
                        }
                        InfoRow { width: parent.width; label: "VPN / 隧道"; value: "已隔离"; valueColor: Theme.success }
                        InfoRow { width: parent.width; label: "公网发现";   value: "已禁用" }
                    }

                    Item { width: 1; height: 14 }

                    Txt {
                        width: parent.width
                        text: "客户端不扫描全网段，仅对已发现的主机进行少量固定端口探测。"
                        size: Theme.textXs
                        tone: "muted"
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    Toast { id: toast }
}
