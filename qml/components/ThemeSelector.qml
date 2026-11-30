import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import "../theme"
import "."

// 外观主题选择器：跟随系统 / 浅色 / 深色，三态持久化到配置。
// HIG 设置行内的值样式：无边框，右侧取值 + 下拉箭头，点按弹出选项。
QQC.ComboBox {
    id: control
    Theme { id: th }

    // 0 system, 1 light, 2 dark —— 与 ConfigStore::themeMode 对齐。
    property var modes: [{ "value": 0 }, { "value": 1 }, { "value": 2 }]
    model: modes

    function label(v) {
        if (v === 1) return app.i18n.dictionary["theme.modeLight"];
        if (v === 2) return app.i18n.dictionary["theme.modeDark"];
        return app.i18n.dictionary["theme.modeSystem"];
    }

    currentIndex: {
        for (var i = 0; i < modes.length; ++i) {
            if (modes[i].value === app.config.themeMode) return i;
        }
        return 0;
    }
    displayText: currentIndex >= 0 && currentIndex < modes.length
                 ? label(modes[currentIndex].value) : ""

    implicitHeight: th.touchTarget
    implicitWidth: Math.min(th.dp(180), contentRow.implicitWidth + th.sp6 * 2 + th.dp(18))
    leftPadding: th.sp2
    rightPadding: th.dp(20)
    topPadding: 0
    bottomPadding: 0
    font.pixelSize: th.fontBody
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    onActivated: function(index) {
        if (index >= 0 && index < modes.length)
            app.applyTheme(modes[index].value);
    }

    background: Rectangle {
        radius: th.radiusSmall
        color: control.pressed ? th.controlPressed
             : control.hovered ? th.controlHover : "transparent"
        Behavior on color { ColorAnimation { duration: th.durationFast } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: th.dp(1)
            radius: th.radiusSmall
            color: "transparent"
            border.width: th.dp(2)
            border.color: th.focusRing
            visible: control.activeFocus
        }
    }

    contentItem: RowLayout {
        id: contentRow
        spacing: th.sp2
        QQC.Label {
            text: control.displayText
            color: control.enabled ? th.secondaryLabel : th.disabledText
            font: control.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
        }
    }

    indicator: Icon {
        name: "chevronDown"
        iconSize: th.dp(13)
        tint: th.tertiaryLabel
        x: control.width - width - th.sp3
        y: (control.height - height) / 2
        rotation: control.pressed ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: th.durationFast } }
    }

    delegate: QQC.ItemDelegate {
        required property var modelData
        required property int index
        width: ListView.view ? ListView.view.width : control.width
        height: th.dp(40)
        highlighted: control.highlightedIndex === index
        hoverEnabled: true

        background: Rectangle {
            radius: th.radiusSmall
            color: control.highlightedIndex === index || control.currentIndex === index
                   ? th.primaryFill : parent.hovered ? th.controlHover : "transparent"
        }
        contentItem: QQC.Label {
            text: control.label(modelData.value)
            color: control.currentIndex === index ? th.primary : th.text
            font.pixelSize: th.fontBody
            font.weight: control.currentIndex === index ? th.weightMedium : th.weightRegular
            leftPadding: th.sp3
            rightPadding: th.sp3
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    popup: QQC.Popup {
        id: popup
        width: Math.max(th.dp(160), Math.min(Math.max(control.width, th.dp(160)), control.Window.width - th.sp8))
        height: Math.min(contentItem.implicitHeight + topPadding + bottomPadding,
                         Math.max(th.touchTarget * 2, control.Window.height - th.sp8), th.dp(300))
        padding: th.sp2
        x: {
            var origin = control.mapToItem(null, 0, 0);
            var desired = origin.x + control.width - width;
            var clamped = Math.max(th.sp2, Math.min(desired, control.Window.width - width - th.sp2));
            return clamped - origin.x;
        }
        y: {
            var origin = control.mapToItem(null, 0, 0);
            var below = origin.y + control.height + th.sp2;
            var above = origin.y - height - th.sp2;
            var desired = control.Window.height - below >= Math.min(height, 176) ? below : above;
            return Math.max(th.sp2, Math.min(desired, control.Window.height - height - th.sp2)) - origin.y;
        }

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            QQC.ScrollIndicator.vertical: QQC.ScrollIndicator {}
        }

        background: Rectangle {
            radius: th.radiusCard
            color: th.isDark ? "#2C2C2E" : "#FFFFFF"
            border.width: 1
            border.color: th.border
        }

        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: th.durationFast } }
        exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: th.durationFast } }
    }
}
