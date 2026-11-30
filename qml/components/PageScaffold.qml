import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// PageScaffold —— 页面骨架：HIG 大标题 + 可滚动内容 + 底部粘性区。
// HIG large-title page: 34pt bold title, 14pt secondary subtitle, optional back row,
// centred max-width content column and a sticky bottom slot.
// 保留旧 API：title / subtitle / showBack / backText / back() / sticky / content /
// contentMaxWidth / localized()。
Rectangle {
    id: root
    Theme { id: th }

    property string title: ""
    property string subtitle: ""
    property bool showBack: false
    property string backText: ""
    signal back()
    property Component sticky: null
    property int contentMaxWidth: th.contentMaxWidth
    default property alias content: contentCol.data

    function localized(key) { return app.i18n.localize(key) }

    color: "transparent"

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentColumn.implicitHeight + (stickyLoader.item ? stickyLoader.item.height + th.sp6 : 0) + th.sp12
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }

        // 滚轮缓动：一格滚轮一步固定步长，用动画过渡，避免硬跳一大段。
        NumberAnimation {
            id: wheelAnim
            target: flick
            property: "contentY"
            duration: 140
            easing.type: Easing.OutCubic
        }

        onMovementStarted: wheelAnim.stop()

        WheelHandler {
            id: pageWheel
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(event) {
                var delta = event.pixelDelta.y;
                if (Math.abs(delta) < 0.01)
                    delta = event.angleDelta.y / 120 * th.wheelStep;
                if (Math.abs(delta) < 0.01) {
                    event.accepted = false;
                    return;
                }

                var maxY = Math.max(0, flick.contentHeight - flick.height);
                var nextY = Math.max(0, Math.min(maxY, flick.contentY - delta));
                if (Math.abs(nextY - flick.contentY) < 0.01) {
                    event.accepted = false;
                    return;
                }

                wheelAnim.stop();
                wheelAnim.from = flick.contentY;
                wheelAnim.to = nextY;
                wheelAnim.start();
                event.accepted = true;
            }
        }

        Column {
            id: contentColumn
            width: Math.min(flick.width - th.pageSideMargin * 2, root.contentMaxWidth)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0

            // 顶部安全区
            Item { width: parent.width; height: th.headerTopGap }

            // 返回行（子页）：与标题左对齐，箭头占 44dp 命中区。
            Item {
                width: parent.width
                height: root.showBack ? th.touchTarget : 0
                visible: root.showBack

                QQC.Button {
                    id: backButton
                    anchors.left: parent.left
                    anchors.leftMargin: -th.sp3
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: Math.max(backContent.implicitWidth + th.sp4, th.touchTarget)
                    implicitHeight: th.touchTarget
                    padding: 0
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    onClicked: root.back()
                    Accessible.role: Accessible.Button
                    Accessible.name: root.backText.length > 0 ? root.backText : root.localized("action.back")

                    contentItem: Row {
                        id: backContent
                        anchors.centerIn: parent
                        spacing: th.sp1
                        Icon {
                            name: "chevronLeft"
                            iconSize: th.dp(20)
                            tint: th.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        QQC.Label {
                            text: root.backText
                            color: th.primary
                            font.pixelSize: th.fontBody
                            anchors.verticalCenter: parent.verticalCenter
                            visible: text.length > 0
                        }
                    }
                    background: Rectangle {
                        radius: th.radiusSmall
                        color: backButton.down ? th.controlPressed
                             : backButton.hovered ? th.controlHover : "transparent"
                        Behavior on color { ColorAnimation { duration: th.durationFast } }
                    }
                }
            }

            Item { width: parent.width; height: root.showBack ? th.sp2 : 0 }

            // 标题区（HIG 大标题，左对齐）
            Column {
                width: parent.width
                spacing: th.sp2
                visible: root.showBack || root.title.length > 0 || root.subtitle.length > 0

                QQC.Label {
                    text: root.localized(root.title)
                    visible: text.length > 0
                    color: th.textPrimary
                    font.pixelSize: th.fontLarge
                    font.weight: th.weightBold
                    font.letterSpacing: -0.4
                    lineHeight: th.lineHeightTight
                    wrapMode: Text.WordWrap
                    width: parent.width
                }
                QQC.Label {
                    text: root.localized(root.subtitle)
                    visible: text.length > 0
                    color: th.secondaryLabel
                    font.pixelSize: th.fontBody
                    lineHeight: th.lineHeightBody
                    wrapMode: Text.WordWrap
                    width: parent.width
                }
            }

            Item { width: parent.width; height: th.headerBottomGap }

            ColumnLayout {
                id: contentCol
                width: parent.width
                spacing: th.sp6
            }

            Item { width: parent.width; height: th.sp12 }
        }
    }

    // 底部粘性区
    Loader {
        id: stickyLoader
        sourceComponent: root.sticky
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: th.pageSideMargin
        anchors.rightMargin: th.pageSideMargin
    }
}
