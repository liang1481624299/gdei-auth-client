import QtQuick
import QtQuick.Controls as QQC
import "../theme"

// BaseSwitch —— HIG 开关（规范 §9.5）。
// 51×31 轨道、27 圆点、200ms 过渡；开启主色、关闭 trackOff；键盘可聚焦并有焦点环。
QQC.Switch {
    id: root
    Theme { id: th }

    implicitWidth: th.dp(51)
    implicitHeight: th.dp(31)
    spacing: 0
    focusPolicy: Qt.StrongFocus

    property string accessibleName: ""
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.accessibleName

    indicator: Rectangle {
        implicitWidth: th.dp(51)
        implicitHeight: th.dp(31)
        x: root.leftPadding
        y: parent.height / 2 - height / 2
        radius: height / 2
        color: root.checked ? th.primary : th.trackOff
        Behavior on color { ColorAnimation { duration: th.duration } }

        // 键盘焦点环
        Rectangle {
            anchors.fill: parent
            anchors.margins: -th.dp(3)
            radius: height / 2
            color: "transparent"
            border.width: th.dp(2)
            border.color: th.focusRing
            visible: root.activeFocus
        }

        Rectangle {
            width: th.dp(27); height: width
            radius: width / 2
            color: th.onSolid
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - th.dp(2) : th.dp(2)
            Behavior on x { NumberAnimation { duration: th.duration; easing.type: Easing.OutCubic } }
            // HIG：开关圆点带极轻投影，表达可拖动的实体感。
            layer.enabled: false
            Rectangle {
                anchors.fill: parent
                anchors.margins: -th.dp(1)
                radius: parent.radius
                color: th.fill(th.shadowColor, th.isDark ? 0.28 : 0.10)
                z: -1
            }
        }
    }

    background: Item { }
    contentItem: Item { }
}
