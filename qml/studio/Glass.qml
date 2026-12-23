import QtQuick
Item {
 id:g
 property Item scene
 property real r:height/2
 property real tint: w.dark?.49:.68
 property bool low:w.flat || GraphicsInfo.api===GraphicsInfo.Software || lens.status===ShaderEffect.Error
 readonly property point pointInScene: {const a=[x,y,width,height,w.width,w.height,parent.x,parent.y];return scene?mapToItem(scene,0,0):Qt.point(0,0)}
 Rectangle{anchors.fill:parent;radius:g.r;visible:g.low;color:w.panel;border.color:w.line}
 ShaderEffectSource {
  id:source;visible:false;sourceItem:g.low?null:g.scene;recursive:false
  sourceRect:Qt.rect(g.pointInScene.x-24,g.pointInScene.y-24,g.width+48,g.height+48)
  textureSize:Qt.size(Math.max(1,Math.round(sourceRect.width)),Math.max(1,Math.round(sourceRect.height)))
 }
 HoverHandler{id:track;enabled:!w.reduce}
 ShaderEffect{
  id:lens;visible:!g.low
  anchors.fill:parent;anchors.margins:-24
  property var scene:source
  property vector2d extent:Qt.vector2d(g.width,g.height)
  property vector2d cursor:track.hovered?Qt.vector2d(track.point.position.x,track.point.position.y):Qt.vector2d(-500,-500)
  property real radius:g.r
  property real blurPx:7
  property real bend:w.glass*.15
  property real dark:w.dark?1:0
  property real hover:track.enabled&&track.hovered?.15:0
  property real paddingPx:24
  property real tint:g.tint
  property real cheap:1
  fragmentShader:"qrc:/lens.frag.qsb"
 }
}
