import QtQuick
import QtQuick.Controls.Basic

Slider {
    id: slider
    required property var lab
    implicitHeight: 34
    leftPadding: 0; rightPadding: 0
    stepSize: 1
    background: Rectangle {
        x: 0; width: slider.width; height: 5; radius: 3
        y: (slider.height-height)/2
        color: slider.lab.night ? "#42ffffff" : "#330b1a39"
        Rectangle {
            width: slider.visualPosition*parent.width; height: parent.height; radius: 3
            color: slider.lab.night ? "#c1deff" : "#2456cb"
        }
    }
    handle: LiquidGlassPanel {
        lab: slider.lab
        width: 42; height: 26; corner: 13
        x: slider.visualPosition*(slider.width-width); y: (slider.height-height)/2
        strength: Math.min(6,lab.refraction); blur: 3
        tintAmount: .72
        scale: slider.pressed ? 1.15 : 1
        Behavior on scale { SpringAnimation { spring: 5; damping: .36 } }
        Rectangle {
            anchors.centerIn: parent; width: 13; height: 3; radius: 2
            color: parent.ink; opacity: .75
        }
    }
}
