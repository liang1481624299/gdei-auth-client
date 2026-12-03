import QtQuick
import QtQuick.Controls.impl
import "../theme"

// Icon.qml — 线条图标 / Line icon.
// 复用项目 qml/desktop/icons 下的 SVG，按设计尺寸与颜色渲染。
Item {
    id: root

    property string name: ""
    property int iconSize: 17
    property color tint: Theme.text

    implicitWidth: iconSize
    implicitHeight: iconSize
    width: iconSize
    height: iconSize

    IconImage {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: root.name.length > 0
                ? Qt.resolvedUrl("../icons/" + root.name + ".svg") : ""
        sourceSize: Qt.size(root.iconSize, root.iconSize)
        color: root.tint
        fillMode: Image.PreserveAspectFit
        smooth: true
        visible: root.name.length > 0
    }
}
