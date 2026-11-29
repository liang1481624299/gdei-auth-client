import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

QQC.Button {
    id: root
    Theme { id: th }

    property var device

    implicitWidth: th.dp(300)
    implicitHeight: body.implicitHeight + th.sp5 * 2
    height: implicitHeight
    hoverEnabled: true
    // 内边距属于 Control 本身：RowLayout 没有 padding 属性，写在这里才生效。
    // Padding belongs to the Control; RowLayout has no padding properties.
    leftPadding: th.sp5
    rightPadding: th.sp5
    topPadding: th.sp5
    bottomPadding: th.sp5

    Accessible.role: Accessible.Button
    Accessible.name: root.joinNonEmpty([root.displayName(), root.displayAddress()])

    function catText(cat) {
        if (cat === "history") return app.i18n.dictionary["devices.cat.history"];
        if (cat === "bound") return app.i18n.dictionary["devices.cat.bound"];
        return app.i18n.dictionary["devices.cat.online"];
    }
    function catColor(cat) {
        if (cat === "history") return th.muted;
        if (cat === "bound") return th.primary;
        return th.success;
    }
    function joinNonEmpty(parts) {
        return parts.filter(function(s) { return s && String(s).length > 0; }).join(" · ");
    }

    // 设备名称：门户只能取到设备类型（PC / macOS / Windows 等），取不到主机名。
    // 预留 device.name 字段（后续本地昵称 / 扩展填充）；为空时用设备类型兜底，再为空显示未知设备占位。
    function displayName() {
        var n = root.device.name;
        if (n && String(n).length > 0) return String(n);
        var t = root.device.deviceType;
        if (t && String(t).length > 0) return String(t);
        return app.i18n.dictionary["devices.unknownName"];
    }
    // 地址行：优先内网 IP；绑定类设备无 IP 时回退 MAC，再为空显示不可用。
    function displayAddress() {
        var ip = root.device.ip;
        if (ip && String(ip).length > 0) return String(ip);
        var mac = root.device.mac;
        if (mac && String(mac).length > 0) return String(mac);
        return app.i18n.dictionary["common.unavailable"];
    }
    function online() { return root.device.category === "online"; }

    contentItem: RowLayout {
        id: body
        spacing: th.sp4

        // 在线状态圆点：在线绿点，历史 / 绑定等离线态灰点。
        Rectangle {
            Layout.preferredWidth: th.dp(10)
            Layout.preferredHeight: th.dp(10)
            Layout.alignment: Qt.AlignVCenter
            radius: th.dp(5)
            color: root.online() ? th.success : th.tertiaryLabel
        }

        BrandIcon {
            osText: (root.device.deviceType || "") + " " + (root.device.os || "")
            iconSize: th.dp(16)
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            spacing: th.sp2
            Layout.fillWidth: true

            RowLayout {
                spacing: th.sp3
                Layout.fillWidth: true

                QQC.Label {
                    text: root.displayName()
                    color: th.text
                    font.weight: th.weightSemibold
                    font.pixelSize: th.fontBody
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }
                BaseBadge {
                    text: root.catText(root.device.category)
                    tint: root.catColor(root.device.category)
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            QQC.Label {
                Layout.fillWidth: true
                text: root.displayAddress()
                color: th.secondaryLabel
                font.pixelSize: th.fontFootnote
                wrapMode: Text.WrapAnywhere
            }

            QQC.Label {
                Layout.fillWidth: true
                // 列表只放摘要，起止时间等细节留给详情页（渐进披露）。
                // The row shows a summary only; full timing details live in the detail page.
                text: root.joinNonEmpty([root.device.service, root.device.duration,
                                         root.device.authStatus, root.device.lostStatus])
                color: th.tertiaryLabel
                font.pixelSize: th.fontFootnote
                wrapMode: Text.WrapAnywhere
                visible: text.length > 0
            }
        }

        // 行尾箭头：明确「这一行可以点进详情」的 affordance。
        // Trailing chevron: makes the row's tap-to-open affordance explicit.
        Icon {
            name: "chevronRight"
            iconSize: th.dp(14)
            tint: th.muted
            Layout.alignment: Qt.AlignVCenter
            visible: root.enabled && !root.down
        }
    }

    background: Rectangle {
        radius: th.radiusSmall
        color: root.down ? th.controlPressed
             : root.hovered ? th.controlHover : th.field
        border.width: 1
        border.color: th.separator
        Behavior on color { ColorAnimation { duration: th.durationFast } }
    }
}
