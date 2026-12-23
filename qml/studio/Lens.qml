import QtQuick

Item {
    id: lens
    required property Surface surface
    property real corner: height/2
    property int kind: 0
    property real pressure: 0
    property real warmth: 0
    property point pointer: Qt.point(0,0)
    readonly property real unit: Math.min(1.2,Math.min(width,height)/32)
    readonly property point origin: {
        // Observe all translations between a moving control and its source.
        let node = lens
        while (node) {
            const geometry = [node.x,node.y,node.width,node.height]
            node = node.parent
        }
        return surface ? mapToItem(surface.substrate,0,0) : Qt.point(0,0)
    }
    Rectangle {
        anchors.fill: parent
        visible: w.flat
        radius: lens.corner
        color: lens.kind===1 ? "#0754b9" : lens.kind===2 ? "#253344" :
               lens.kind===3 ? "#ffffff" : w.pick
        border.color: w.track
        opacity: 1-.14*lens.pressure
    }
    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -6
        visible: !w.flat && !!lens.surface
        property var backdrop: lens.surface
        readonly property rect rectInSource: lens.surface ? lens.surface.area : Qt.rect(0,0,1,1)
        property vector2d extent: Qt.vector2d(lens.width,lens.height)
        property vector4d region: Qt.vector4d(lens.origin.x-rectInSource.x,lens.origin.y-rectInSource.y,
                                               1/Math.max(1,rectInSource.width),1/Math.max(1,rectInSource.height))
        property vector4d profile: Qt.vector4d(lens.corner, Math.max(1,w.bevel*lens.unit),
                                                w.bend*lens.unit*w.glass/75, w.rim*Math.max(.7,lens.unit))
        property vector4d light: Qt.vector4d(w.glass/75,w.dark?1:0,w.lift*lens.unit,lens.kind)
        property vector4d gesture: Qt.vector4d(lens.pointer.x,lens.pointer.y,w.reduce?0:lens.warmth,lens.pressure)
        fragmentShader: "qrc:/button.frag.qsb"
        onStatusChanged: if (status===ShaderEffect.Error) {console.warn(log); w.shaderFailed=true}
    }
}
