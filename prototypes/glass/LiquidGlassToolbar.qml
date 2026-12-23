import QtQuick
import QtQuick.Controls.Basic

LiquidGlassPanel {
    id: bar
    implicitWidth: 478; implicitHeight: 62; corner: 31
    tintAmount: .54
    Row {
        anchors.centerIn: parent; spacing: 5
        Repeater {
            model: [bar.lab.liquid ? "液态玻璃" : "毛玻璃",
                    bar.lab.night ? "深色背景" : "浅色背景",
                    bar.lab.playing ? "暂停动态" : "播放动态",
                    ["简洁模式","节能模式","高画质"][bar.lab.quality]]
            delegate: AbstractButton {
                id: option
                required property string modelData
                required property int index
                width: 110; height: 44; hoverEnabled: true
                text: modelData
                background: Rectangle {
                    radius: 22; color: bar.ink
                    opacity: option.down ? .28 : option.hovered || option.visualFocus ? .17 :
                             option.index === 0 ? .10 : 0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                }
                contentItem: Text {
                    text: option.modelData; font.pixelSize: 14; color: bar.ink
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                }
                onClicked: {
                    if (index === 0) bar.lab.liquid = !bar.lab.liquid
                    if (index === 1) bar.lab.night = !bar.lab.night
                    if (index === 2) bar.lab.playing = !bar.lab.playing
                    if (index === 3 && !bar.lab.software) bar.lab.quality = (bar.lab.quality+2)%3
                }
            }
        }
    }
}
