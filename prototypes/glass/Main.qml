import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window

ApplicationWindow {
    id: windowRoot

    required property url sample
    width: 1000; height: 650
    minimumWidth: 680; minimumHeight: 520
    visible: false
    title: "Luma Studio   /   玻璃材质实验"
    font.family: "Microsoft YaHei UI"
    color: "#14203a"
    readonly property alias backdrop: scenery
    readonly property point pointer: tracker.hovered ? tracker.point.position : Qt.point(155,120)
    readonly property bool software: scenery.GraphicsInfo.api === GraphicsInfo.Software
    property bool night: false
    property bool liquid: true
    property bool playing: true
    property bool multiple: Qt.application.arguments.includes("--many")
    property int quality: software || Qt.application.arguments.includes("--flat") ? 0 :
                          Qt.application.arguments.includes("--eco") ? 1 : 2
    property real blurRadius: Qt.application.arguments.includes("--wide") ? 18 :
                              Qt.application.arguments.includes("--clear") ? 0 : 7
    property real refraction: 16
    property int layoutRevision: 0
    onWidthChanged: Qt.callLater(relayout)
    onHeightChanged: Qt.callLater(relayout)
    function relayout() { layoutRevision++ }
    Component.onCompleted: Qt.callLater(relayout)

    Item {
        id: scenery
        anchors.fill: parent
        clip: true
        Image {
            anchors.centerIn: parent
            width: parent.width*1.15; height: parent.height*1.12
            source: windowRoot.sample; fillMode: Image.PreserveAspectCrop
            SequentialAnimation on anchors.horizontalCenterOffset {
                running: true; paused: !windowRoot.playing
                loops: Animation.Infinite
                NumberAnimation { from: -30; to: 38; duration: 6500; easing.type: Easing.InOutSine }
                NumberAnimation { from: 38; to: -30; duration: 6500; easing.type: Easing.InOutSine }
            }
        }
        // 细线经过玻璃边沿，便于观察折射和毛玻璃的差别。
        Item {
            x: parent.width*.7; y: parent.height*.36
            RotationAnimation on rotation {
                from: 0; to: 360; duration: 42000; loops: Animation.Infinite
                paused: !windowRoot.playing
            }
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    width: 388+index*95; height: width; x: -width/2; y: x
                    radius: width/2; color: "transparent"
                    border.color: "#7effffff"; border.width: 1
                    rotation: 122*index+40
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -width/2; width: 10+4*parent.index; height: width; radius: width/2
                        color: "#fff7e8"
                    }
                }
            }
        }
        Rectangle {
            anchors.fill: parent; color: "#041330"
            opacity: windowRoot.night ? .61 : 0
            Behavior on opacity { NumberAnimation { duration: 260 } }
        }
    }
    HoverHandler { id: tracker; blocking: false }

    LiquidGlassPanel {
        id: hero
        lab: windowRoot
        x: Math.round(parent.width*.081)
        y: Math.round((parent.height-height-68)/2)
        width: 344; height: 324
        Column {
            x: 30; y: 28; width: parent.width-60; spacing: 0
            Text {
                text: "L U M A    /    M A T E R I A L    0 1"
                color: hero.ink; font.pixelSize: 11; font.bold: true; height: 26
            }
            Text {
                text: !windowRoot.quality ? "简洁模式" : windowRoot.liquid ? "液态玻璃" : "毛玻璃"
                color: hero.ink; font.pixelSize: 32; font.bold: true; height: 66
            }
            component Caption: Item {
                required property string label
                required property int number
                width: 284; height: 27
                Text { text: parent.label; color: hero.ink; font.pixelSize: 15; font.weight: Font.DemiBold }
                Text {
                    anchors.right: parent.right
                    text: parent.number + " px"; color: hero.ink; font.pixelSize: 14
                }
            }
            Caption { label: "模糊半径"; number: windowRoot.quality ? windowRoot.blurRadius : 0 }
            LiquidGlassSlider {
                lab: windowRoot; width: parent.width; from: 0; to: 18; value: windowRoot.blurRadius
                enabled: windowRoot.quality > 0; opacity: enabled ? 1 : .4
                onMoved: windowRoot.blurRadius = value
            }
            Item { width: 1; height: 26 }
            Caption { label: "边缘折射"; number: windowRoot.liquid && windowRoot.quality ? windowRoot.refraction : 0 }
            LiquidGlassSlider {
                lab: windowRoot; width: parent.width; from: 0; to: 24; value: windowRoot.refraction
                enabled: windowRoot.liquid && windowRoot.quality; opacity: enabled ? 1 : .4
                onMoved: windowRoot.refraction = value
            }
        }
    }
    LiquidGlassButton {
        lab: windowRoot
        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 32
        text: windowRoot.multiple ? "收起面板" : "多面板测试"
        onClicked: windowRoot.multiple = !windowRoot.multiple
    }
    Repeater {
        model: windowRoot.multiple ? 3 : 0
        LiquidGlassPanel {
            required property int index
            lab: windowRoot
            width: Math.min(260,windowRoot.width*.31); height: 80; corner: 25
            x: windowRoot.width-width-36
            y: Math.round((windowRoot.height-270)/2)+index*93
            blur: [0,7,18][index]
            Text {
                anchors.centerIn: parent; color: parent.ink
                text: "0" + (parent.index+1) + "    /    模糊  " + parent.blur + " px"
                font.pixelSize: 15; font.weight: Font.DemiBold
            }
        }
    }
    LiquidGlassToolbar {
        lab: windowRoot
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 28
    }
}


