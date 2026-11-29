import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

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
    width: Math.min(th.dp(420), Math.max(0, parent.width - th.sp8))
    modal: true
    focus: true
    padding: th.sp10
    closePolicy: QQC.Popup.CloseOnEscape

    QQC.Overlay.modal: Rectangle { color: th.overlay }

    contentItem: QQC.ScrollView {
        id: dialogScroll
        clip: true
        implicitHeight: Math.min(dialogColumn.implicitHeight + th.sp8,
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
            spacing: th.sp4

            QQC.Label {
                text: dialog.title
                color: th.textPrimary
                font.pixelSize: th.fontTitle3
                font.weight: th.weightSemibold
                wrapMode: Text.Wrap
                visible: text.length > 0
                Layout.fillWidth: true
            }
            QQC.Label {
                text: dialog.message
                color: th.text
                font.pixelSize: th.fontBody
                wrapMode: Text.Wrap
                visible: text.length > 0
                Layout.fillWidth: true
            }
            QQC.Label {
                text: dialog.detail
                color: th.muted
                font.pixelSize: th.fontFootnote
                wrapMode: Text.WrapAnywhere
                visible: text.length > 0
                Layout.fillWidth: true
            }
        }
    }

    footer: RowLayout {
        spacing: th.sp4

        Item { Layout.fillWidth: true }
        BaseButton {
            id: cancelButton
            text: dialog.cancelText
            type: "ghost"
            visible: dialog.showCancel && text.length > 0
            // 破坏性操作默认焦点给「取消」，回车不会误伤数据。
            // For destructive dialogs the safe action takes default focus.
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

    background: Rectangle {
        radius: th.radiusCard
        color: th.card
        border.width: 1
        border.color: th.border
    }

    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: th.durationNormal } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: th.durationFast } }

    // Esc 已在 closePolicy 处理；这里补上「取消按钮」的键盘可达性。
    // Esc is handled by closePolicy; this keeps the cancel button keyboard-reachable.
    onOpened: {
        if (dialog.destructive && dialog.showCancel)
            cancelButton.forceActiveFocus();
        else
            confirmButton.forceActiveFocus();
    }
}
