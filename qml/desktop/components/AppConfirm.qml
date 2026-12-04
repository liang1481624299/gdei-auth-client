import QtQuick
import QtQuick.Controls
import "../theme"

// AppConfirm.qml — 确认弹窗 / Confirmation dialog.
// 对应 app.css 的 .dialog：480 宽、14 圆角、右下按钮组。
Dialog {
    id: root

    property string heading: ""
    property string message: ""
    property string confirmText: "确认"
    property string cancelText: "取消"
    property bool destructive: false

    signal confirmed()

    modal: true
    width: 480
    padding: 22
    closePolicy: Popup.CloseOnEscape

    Overlay.modal: Rectangle { color: Theme.overlay }

    background: Rectangle {
        radius: Theme.radiusLg
        color: Theme.surface
        border.width: 1
        border.color: Theme.line
    }

    contentItem: Column {
        spacing: 8

        Txt {
            width: parent.width
            text: root.heading
            size: Theme.textLg
            weight: Font.DemiBold
        }

        Txt {
            width: parent.width
            text: root.message
            size: Theme.textSm
            tone: "muted"
            wrapMode: Text.WordWrap
            lineHeight: 1.7
        }

        Item {
            width: parent.width
            height: 50

            Row {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                spacing: 8

                Btn {
                    label: root.cancelText
                    onClicked: root.close()
                }

                Btn {
                    label: root.confirmText
                    variant: root.destructive ? "danger" : "primary"
                    onClicked: {
                        root.close()
                        root.confirmed()
                    }
                }
            }
        }
    }
}
