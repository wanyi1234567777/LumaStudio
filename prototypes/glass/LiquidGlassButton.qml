import QtQuick
import QtQuick.Controls.Basic

AbstractButton {
    id: button
    required property var lab
    implicitWidth: 116; implicitHeight: 46
    hoverEnabled: true
    scale: down ? .92 : hovered ? 1.035 : 1
    Behavior on scale { SpringAnimation { spring: 4; damping: .34; epsilon: .001 } }
    background: LiquidGlassPanel {
        lab: button.lab
        corner: height/2
        strength: Math.min(9, lab.refraction)
        tintAmount: .52
        highlight: button.hovered || button.visualFocus ? 1 : 0
        Behavior on highlight { NumberAnimation { duration: 180 } }
    }
    contentItem: Text {
        text: button.text
        font.pixelSize: 14; font.weight: Font.DemiBold
        color: button.lab.night ? "white" : "#10172e"
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
    }
}
