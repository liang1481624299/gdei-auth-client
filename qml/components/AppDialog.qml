import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// AppDialog —— HIG 提醒弹窗（规范 §9.2）。
// 只用于打断任务也必须知道的关键信息；标题具体、描述完整句子、最多三个按钮、
// 破坏性操作走危险样式且必须提供取消出口；Esc / 取消按钮均可关闭。
QQC.Dialog {
    id: dialog
    Theme { id: th }

    property string message: ""
    property string detail: ""
    property string confirmText: ""
    property string cancelText: ""
    property bool showCancel: false
    property bool destructive: false

    parent: QQC.Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(th.dp(400), Math.max(0, parent.width - th.sp10 * 2))
    modal: true
    focus: true
    padding: th.sp10
    closePolicy: QQC.Popup.CloseOnEscape

    QQC.Overlay.modal: Rectangle { color: th.overlay }

    contentItem: QQC.ScrollView {
        id: dialogScroll
        clip: true
        implicitHeight: Math.min(dialogColumn.implicitHeight + th.sp2,
                                  Math.max(th.dp(180), dialog.parent.height - th.sp16))
        contentWidth: availableWidth
        contentHeight: dialogColumn.implicitHeight
        QQC.ScrollBar.vertical.policy: QQC.ScrollBar.AsNeeded
        QQC.ScrollBar.horizontal.policy: QQC.ScrollBar.AlwaysOff
        background: Rectangle { color: "transparent" }
        Component.onCompleted: contentItem.boundsBehavior = Flickable.StopAtBounds

        ColumnLayout {
            id: dialogColumn
            width: dialogScroll.availableWidth
            spacing: th.sp3

            QQC.Label {
                text: dialog.title
                color: th.textPrimary
                font.pixelSize: th.fontTitle3
                font.weight: th.weightSemibold
                lineHeight: th.lineHeightTight
                wrapMode: Text.Wrap
                visible: text.length > 0
                Layout.fillWidth: true
            }
            QQC.Label {
                text: dialog.message
                color: th.secondaryLabel
                font.pixelSize: th.fontSubhead
                lineHeight: th.lineHeightBody
                wrapMode: Text.Wrap
                visible: text.length > 0
                Layout.fillWidth: true
            }
            QQC.Label {
                text: dialog.detail
                color: th.tertiaryLabel
                font.pixelSize: th.fontFootnote
                font.family: th.monoFontFamily
                lineHeight: th.lineHeightBody
                wrapMode: Text.WrapAnywhere
                visible: text.length > 0
                Layout.fillWidth: true
            }
        }
    }

    footer: ColumnLayout {
        spacing: th.sp3

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: -dialog.padding
            Layout.rightMargin: -dialog.padding
            height: th.dp(1)
            color: th.separator
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: th.sp4

            Item { Layout.fillWidth: true }
            BaseButton {
                id: cancelButton
                text: dialog.cancelText
                type: "ghost"
                visible: dialog.showCancel && text.length > 0
                // 破坏性操作默认焦点给「取消」，回车不会误伤数据。
                focus: dialog.destructive && dialog.showCancel
                onClicked: dialog.reject()
            }
            BaseButton {
                id: confirmButton
                text: dialog.confirmText
                type: dialog.destructive ? "danger" : "primary"
                visible: text.length > 0
                focus: !(dialog.destructive && dialog.showCancel)
                onClicked: dialog.accept()
            }
        }
    }

    background: Rectangle {
        radius: th.radiusLarge
        color: th.isDark ? "#2C2C2E" : "#FFFFFF"
        border.width: 1
        border.color: th.isDark ? "#3A3A3C" : "#E5E5EA"
    }

    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: th.durationNormal } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: th.durationFast } }

    onOpened: {
        if (dialog.destructive && dialog.showCancel)
            cancelButton.forceActiveFocus();
        else
            confirmButton.forceActiveFocus();
    }
}
