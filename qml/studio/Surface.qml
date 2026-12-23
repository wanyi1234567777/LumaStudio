import QtQuick

ShaderEffectSource {
    id: surface
    required property Item substrate
    property rect area: Qt.rect(0,0,substrate.width,substrate.height)
    visible: false
    recursive: false
    smooth: true
    sourceItem: w.flat || w.legacy ? null : substrate
    sourceRect: area
    textureSize: Qt.size(Math.max(1,Math.ceil(area.width*Screen.devicePixelRatio)),
                         Math.max(1,Math.ceil(area.height*Screen.devicePixelRatio)))
}
