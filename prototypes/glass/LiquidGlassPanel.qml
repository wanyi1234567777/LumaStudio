import QtQuick
import QtQuick.Window

Item {
    id: panel
    required property var lab
    property real corner: 34
    property real tintAmount: 0.44
    property real highlight: 0
    property real strength: lab.refraction
    property real blur: lab.blurRadius
    readonly property bool fallback: lab.quality === 0
    readonly property real pad: 28
    readonly property color ink: lab.night ? "#ffffff" : "#10172e"
    // 仅截取独立背景子树；工具栏、滑块等均不在该子树内。
    readonly property point origin: {
        const geometry = [x, y, width, height, lab.width, lab.height, lab.layoutRevision]
        return panel.mapToItem(lab.backdrop, 0, 0)
    }
    Rectangle {
        anchors.fill: parent; visible: panel.fallback
        radius: panel.corner
        color: panel.lab.night ? "#ed162039" : "#eef3f6ff"
        border.color: "#80ffffff"
    }
    ShaderEffectSource {
        id: capture
        visible: false
        sourceItem: panel.fallback ? null : panel.lab.backdrop
        sourceRect: Qt.rect(panel.origin.x-panel.pad, panel.origin.y-panel.pad,
                            panel.width+2*panel.pad, panel.height+2*panel.pad)
        readonly property real factor: Math.min(2, Screen.devicePixelRatio) *
                                       (panel.lab.quality === 2 ? .8 : .4)
        textureSize: Qt.size(Math.ceil(sourceRect.width*factor), Math.ceil(sourceRect.height*factor))
        live: !panel.fallback
        recursive: false; smooth: true
    }
    ShaderEffect {
        anchors.fill: parent; anchors.margins: -panel.pad
        visible: !panel.fallback
        property var scene: capture
        property vector2d extent: Qt.vector2d(panel.width, panel.height)
        property vector2d cursor: Qt.vector2d(panel.lab.pointer.x-panel.origin.x,
                                              panel.lab.pointer.y-panel.origin.y)
        property real radius: panel.corner
        property real blurPx: panel.blur
        property real bend: panel.lab.liquid ? panel.strength : 0
        property real dark: panel.lab.night ? 1 : 0
        property real hover: panel.highlight
        property real paddingPx: panel.pad
        property real tint: panel.tintAmount
        property real cheap: panel.lab.quality === 1 ? 1 : 0
        fragmentShader: "qrc:/shaders/lens.frag.qsb"
        onStatusChanged: if (status === ShaderEffect.Error) {
            console.warn(log)
            panel.lab.quality = 0
        }
    }
}
