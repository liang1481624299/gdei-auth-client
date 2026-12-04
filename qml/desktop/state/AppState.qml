pragma Singleton
// AppState.qml — 跨页面的导航选择状态 / Cross-page navigation selection.
// 业务数据全部来自 C++ 控制器；这里只保留「点开某台设备」时页面之间传递的键。
import QtQuick

QtObject {
    property int selectedDevice: 0
    property string selectedDeviceMac: ""
    property string selectedDeviceIp: ""
}
