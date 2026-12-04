import QtQuick
import "../theme"
import "../components"

// DiagnosticsPage.qml — 网络诊断 / Network diagnostics.
// 只展示 C++ 侧真实状态与探测结果：网卡、认证、发现、HTTP、DoH、门户编码。
AppShell {
    id: root

    current: "diagnostics"
    pageTitle: "网络诊断"

    signal navigationRequested(string screen)

    onNavigate: function (screen) { root.navigationRequested(screen) }

    readonly property bool hasBackend: typeof app !== "undefined" && app !== null

    // 诊断行：key / title / detail / ok / running / checked / time。
    property var rows: []
    property int pending: 0
    property int elapsedMs: 0
    property string lastCheck: "尚未运行"
    property double clockTick: 0

    readonly property bool running: root.pending > 0
    readonly property int passedCount: {
        var n = 0
        for (var i = 0; i < root.rows.length; ++i)
            if (root.rows[i].ok)
                n += 1
        return n
    }
    readonly property int failedCount: {
        var n = 0
        for (var i = 0; i < root.rows.length; ++i)
            if (!root.rows[i].ok && !root.rows[i].running && root.rows[i].checked)
                n += 1
        return n
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.hasBackend && app.auth.online
        onTriggered: root.clockTick += 1
    }

    function fmtDuration(ms) {
        var total = Math.max(0, Math.floor(ms / 1000))
        var h = Math.floor(total / 3600)
        var m = Math.floor((total % 3600) / 60)
        var s = total % 60
        var mm = (h > 0 && m < 10 ? "0" : "") + m
        var ss = (s < 10 ? "0" : "") + s
        return h > 0 ? h + ":" + mm + ":" + ss : mm + ":" + ss
    }

    function onlineFor() {
        if (!root.hasBackend || !app.auth.online || app.auth.onlineSinceMs <= 0)
            return ""
        root.clockTick
        return root.fmtDuration(Date.now() - app.auth.onlineSinceMs)
    }

    function nicDetail() {
        if (!root.hasBackend)
            return "诊断服务未就绪"
        if (!app.network.available)
            return "未找到可用的活动网卡"
        var name = String(app.network.interfaceHumanName || app.network.interfaceName || "—")
        var ip = String(app.network.sourceIp || "—")
        var mask = String(app.network.netmask || "")
        return name + " · " + ip + (mask.length > 0 ? " / " + mask : "")
    }

    function baseRows() {
        var online = root.hasBackend && app.auth.online
        var discovered = root.hasBackend && app.lanDiscovery.running
        return [
            {
                "key": "nic",
                "title": "本机网络接口",
                "detail": root.nicDetail(),
                "ok": root.hasBackend && app.network.available,
                "running": false,
                "checked": true,
                "time": root.hasBackend && app.network.available ? app.network.interfaceName : "—"
            },
            {
                "key": "auth",
                "title": "校园网认证",
                "detail": online
                          ? "门户会话在线" + (root.onlineFor().length > 0 ? " · 已在线 " + root.onlineFor() : "")
                            + (app.auth.latencyMs > 0 ? " · 最近延迟 " + app.auth.latencyMs + " ms" : "")
                          : "当前未通过校园网认证",
                "ok": online,
                "running": false,
                "checked": true,
                "time": online ? "在线" : "离线"
            },
            {
                "key": "discovery",
                "title": "内网发现",
                "detail": discovered
                          ? "发现服务运行中 · 当前 " + app.lanDiscovery.totalCount + " 个节点"
                          : "发现服务未运行",
                "ok": discovered,
                "running": false,
                "checked": true,
                "time": discovered ? app.lanDiscovery.totalCount + " 节点" : "已停止"
            },
            {
                "key": "http",
                "title": "外网 HTTP 探测",
                "detail": "尚未运行",
                "ok": false,
                "running": false,
                "checked": false,
                "time": ""
            },
            {
                "key": "doh",
                "title": "DoH 解析",
                "detail": "尚未运行",
                "ok": false,
                "running": false,
                "checked": false,
                "time": ""
            },
            {
                "key": "encoding",
                "title": "门户页编码",
                "detail": "尚未运行",
                "ok": false,
                "running": false,
                "checked": false,
                "time": ""
            }
        ]
    }

    function patchRow(key, patch) {
        var list = root.rows.slice()
        for (var i = 0; i < list.length; ++i) {
            if (list[i].key !== key)
                continue
            var next = {}
            for (var k in list[i])
                next[k] = list[i][k]
            for (var p in patch)
                next[p] = patch[p]
            list[i] = next
            break
        }
        root.rows = list
    }

    function refreshSnapshot() {
        if (!root.hasBackend)
            return
        var base = root.baseRows()
        var old = root.rows
        for (var i = 0; i < base.length; ++i) {
            for (var j = 0; j < old.length; ++j) {
                if (old[j].key === base[i].key && old[j].checked && old[j].key !== "nic"
                        && old[j].key !== "auth" && old[j].key !== "discovery") {
                    base[i] = old[j]
                    break
                }
            }
        }
        root.rows = base
    }

    function startDiagnostics() {
        if (!root.hasBackend) {
            toast.flash("诊断服务未就绪")
            return
        }
        root.rows = root.baseRows()
        root.pending = 3
        root.elapsedMs = 0
        root.runStarted = Date.now()
        root.patchRow("http", { "detail": "正在探测…", "running": true, "checked": false, "ok": false })
        root.patchRow("doh", { "detail": "正在比较 DoH 端点…", "running": true, "checked": false, "ok": false })
        root.patchRow("encoding", { "detail": "正在读取门户响应…", "running": true, "checked": false, "ok": false })
        app.diagnostics.probeHttp()
        app.diagnostics.probeDoh()
        app.diagnostics.sniffCharset()
    }

    property double runStarted: 0

    function finishOne() {
        root.pending = Math.max(0, root.pending - 1)
        if (root.pending === 0) {
            root.elapsedMs = Date.now() - root.runStarted
            root.lastCheck = Qt.formatTime(new Date(), "HH:mm:ss")
            root.refreshSnapshot()
            toast.flash(root.failedCount > 0
                        ? "诊断完成 · " + root.failedCount + " 项需要关注"
                        : "诊断完成 · 全部通过")
        }
    }

    function errorText(code) {
        return code === "timeout" ? "超时"
             : code === "network" ? "网络错误"
             : code.length > 0 ? code : "失败"
    }

    Connections {
        target: root.hasBackend ? app.diagnostics : null

        function onHttpProbeFinished(ok, status, ms, url, error) {
            var detail = ok
                    ? "HTTP " + status + " · " + ms + " ms · " + url
                    : root.errorText(error) + " · " + url
            root.patchRow("http", {
                "detail": detail,
                "ok": ok,
                "running": false,
                "checked": true,
                "time": ms + " ms"
            })
            root.finishOne()
        }

        function onDohProbeFinished(results) {
            var okCount = 0
            var best = -1
            var names = []
            for (var i = 0; i < results.length; ++i) {
                var row = results[i]
                names.push(row.name + (row.ok ? " " + row.ms + " ms" : " 失败"))
                if (row.ok) {
                    okCount += 1
                    if (best < 0 || row.ms < best)
                        best = row.ms
                }
            }
            root.patchRow("doh", {
                "detail": names.length > 0 ? names.join(" · ") : "没有可用的 DoH 端点",
                "ok": okCount > 0,
                "running": false,
                "checked": true,
                "time": best >= 0 ? best + " ms" : "失败"
            })
            root.finishOne()
        }

        function onEncodingFinished(ok, charset, url, error) {
            root.patchRow("encoding", {
                "detail": ok ? charset + " · " + url
                             : root.errorText(error) + " · " + url,
                "ok": ok,
                "running": false,
                "checked": true,
                "time": ok ? charset : "未识别"
            })
            root.finishOne()
        }
    }

    Component.onCompleted: root.refreshSnapshot()

    function rowColor(row) {
        if (row.running) return Theme.brandSoft
        return row.ok ? Theme.successSoft : (row.checked ? Theme.warningSoft : Theme.surface2)
    }

    function rowTint(row) {
        if (row.running) return Theme.brand
        return row.ok ? Theme.success : (row.checked ? Theme.warning : Theme.muted)
    }

    function rowIcon(row) {
        if (row.running) return "refresh"
        if (row.ok) return "check"
        return row.checked ? "info" : "activity"
    }

    // ==================== 页头 ====================
    Item {
        width: parent.width
        height: 54

        PageHead {
            anchors.left: parent.left
            anchors.top: parent.top
            title: "网络诊断"
            subtitle: "检查本机网卡、校园认证、DNS 与外网连通性。"

            Btn {
                label: root.running ? "检查中…" : "开始诊断"
                iconName: "activity"
                variant: "primary"
                enabled: !root.running
                onClicked: root.startDiagnostics()
            }
        }
    }

    Item { width: 1; height: 22 }

    Row {
        width: parent.width
        spacing: 16

        // ---- 左栏 ----
        Column {
            width: parent.width - 316
            spacing: 16

            // 诊断结果
            Rectangle {
                width: parent.width
                height: resultColumn.implicitHeight
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: resultColumn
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
                            spacing: 8

                            Txt { text: "诊断结果"; size: Theme.textBase; weight: Font.DemiBold }
                            StatusPill {
                                label: root.running ? "检查中"
                                     : root.failedCount > 0 ? root.failedCount + " 项异常"
                                     : root.lastCheck === "尚未运行" ? "未运行"
                                     : root.passedCount + " 项通过"
                                variant: root.running || root.lastCheck === "尚未运行" ? "neutral"
                                       : root.failedCount > 0 ? "warning" : "success"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        Txt {
                            anchors.right: parent.right
                            anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            text: "最近检查：" + root.lastCheck
                            size: Theme.textXs
                            tone: "muted"
                        }
                    }

                    Repeater {
                        model: root.rows

                        delegate: Item {
                            width: resultColumn.width
                            height: 58

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: index === root.rows.length - 1 ? 0 : 1
                                color: Theme.line
                            }

                            Rectangle {
                                id: diagSymbol
                                x: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30
                                height: 30
                                radius: 15
                                color: root.rowColor(modelData)

                                Icon {
                                    anchors.centerIn: parent
                                    name: root.rowIcon(modelData)
                                    iconSize: 15
                                    tint: root.rowTint(modelData)
                                }
                            }

                            Column {
                                anchors.left: diagSymbol.right
                                anchors.leftMargin: 12
                                anchors.right: diagTime.left
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Txt {
                                    text: modelData.title
                                    size: Theme.textSm
                                    weight: Font.Medium
                                    color: Theme.text
                                }
                                Txt {
                                    width: parent.width
                                    text: modelData.detail
                                    size: Theme.textXs
                                    tone: "muted"
                                    elide: Text.ElideRight
                                }
                            }

                            Txt {
                                id: diagTime
                                anchors.right: parent.right
                                anchors.rightMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.time
                                size: Theme.textXs
                                tone: "muted"
                            }
                        }
                    }
                }
            }

            // 本机网络
            Rectangle {
                width: parent.width
                height: nicColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: nicColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 18

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "本机网络"; size: Theme.textBase; weight: Font.DemiBold }
                        Txt {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.hasBackend && app.network.available ? "已检测" : "不可用"
                            size: Theme.textXs
                            tone: "muted"
                        }
                    }

                    Item { width: 1; height: 12 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 10 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow {
                            width: parent.width
                            label: "活动网卡"
                            value: root.hasBackend && app.network.available
                                   ? String(app.network.interfaceHumanName || app.network.interfaceName)
                                   : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "本机地址"
                            value: root.hasBackend && app.network.available ? app.network.sourceIp : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "网关"
                            value: root.hasBackend && app.network.gateway.length > 0 ? app.network.gateway : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "DNS"
                            value: root.hasBackend && app.network.dns.length > 0 ? app.network.dns : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "门户目标"
                            value: root.hasBackend && app.network.targetIp.length > 0 ? app.network.targetIp : "—"
                        }
                    }
                }
            }
        }

        // ---- 右栏 ----
        Column {
            width: 300
            spacing: 16

            Rectangle {
                width: parent.width
                height: summaryColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: summaryColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 18

                        Txt { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "诊断摘要"; size: Theme.textSm; weight: Font.DemiBold }
                        Badge {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            label: root.running ? "检查中"
                                 : root.failedCount > 0 ? "需要关注"
                                 : root.lastCheck === "尚未运行" ? "未运行" : "全部通过"
                            variant: root.running || root.lastCheck === "尚未运行" ? "neutral"
                                   : root.failedCount > 0 ? "neutral" : "success"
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
                            label: "通过项目"
                            value: root.lastCheck === "尚未运行" ? "—" : root.passedCount + " / " + root.rows.length
                        }
                        InfoRow {
                            width: parent.width
                            label: "检查耗时"
                            value: root.elapsedMs > 0 ? (root.elapsedMs / 1000).toFixed(1) + " 秒" : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "认证延迟"
                            value: root.hasBackend && app.auth.latencyMs > 0 ? app.auth.latencyMs + " ms" : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "探测成功 / 总数"
                            value: root.hasBackend
                                   ? app.auth.probeCount + " / " + (app.auth.probeCount + app.auth.probeFailureCount)
                                   : "—"
                        }
                    }
                }
            }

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

                    Txt { text: "服务状态"; size: Theme.textSm; weight: Font.DemiBold; height: 18 }

                    Item { width: 1; height: 15 }
                    Rectangle { width: parent.width; height: 1; color: Theme.line }
                    Item { width: 1; height: 12 }

                    Column {
                        width: parent.width
                        spacing: 8

                        InfoRow {
                            width: parent.width
                            label: "在线时长"
                            value: root.onlineFor().length > 0 ? root.onlineFor() : "—"
                        }
                        InfoRow {
                            width: parent.width
                            label: "内网发现"
                            value: root.hasBackend && app.lanDiscovery.running
                                   ? "运行中 · " + app.lanDiscovery.totalCount + " 节点"
                                   : "已停止"
                        }
                        InfoRow {
                            width: parent.width
                            label: "校园网卡"
                            value: root.hasBackend && app.network.campusReachable
                                   ? String(app.network.campusInterfaceName || "已识别")
                                   : "未识别"
                        }
                        InfoRow {
                            width: parent.width
                            label: "证书校验"
                            value: root.hasBackend && app.config.allowInsecureSsl ? "已放宽" : "严格"
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: helpColumn.implicitHeight + 36
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.line

                Column {
                    id: helpColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 0

                    Txt { text: "需要帮助？"; size: Theme.textSm; weight: Font.DemiBold; height: 18 }

                    Item { width: 1; height: 10 }

                    Txt {
                        width: parent.width
                        text: "如果校园网认证失败，先确认当前连接的是学校有线网络或校内 Wi-Fi，再检查账号是否能在学校门户正常登录。"
                        size: Theme.textXs
                        tone: "muted"
                        wrapMode: Text.WordWrap
                    }

                    Item { width: 1; height: 14 }

                    Column {
                        width: parent.width
                        spacing: 8

                        Btn {
                            width: parent.width
                            label: "查看排查指南"
                            onClicked: root.navigationRequested("troubleshooting")
                        }
                        Btn {
                            width: parent.width
                            label: "打开日志与事件"
                            onClicked: root.navigationRequested("logs")
                        }
                    }
                }
            }
        }
    }

    Toast { id: toast }
}
