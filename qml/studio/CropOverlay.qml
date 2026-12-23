import QtQuick
Item {
 id:overlay
 required property Item photoItem
 readonly property real scaleX:photoItem.width/w.iw
 readonly property real scaleY:photoItem.height/w.ih
 readonly property var box:w.op==="crop"?w.numbers:[0,0,0,0]
 Rectangle{
  id:frame
  x:overlay.photoItem.x+(overlay.box[0]||0)*overlay.scaleX
  y:overlay.photoItem.y+(overlay.box[1]||0)*overlay.scaleY
  width:(overlay.box[2]||0)*overlay.scaleX;height:(overlay.box[3]||0)*overlay.scaleY
  color:"#150055bb";border.color:"white"
  Repeater{model:4
   Rectangle{required property int index;width:11;height:11;radius:3;color:"white";border.color:"#1766bc"
    x:(index%2?frame.width:0)-5;y:(index>=2?frame.height:0)-5}
  }
  Rectangle{x:7;y:7;width:sizeText.width+14;height:24;radius:6;color:"#ba121519"
   T{id:sizeText;anchors.centerIn:parent;px:11;color:"white";text:overlay.box[2]+" × "+overlay.box[3]}}
 }
 MouseArea{
  objectName:"cropArea";anchors.fill:parent
  property var initial
  property int ax;property int ay;property bool moveBox
  function px(m){return Math.min(w.iw,Math.max(0,Math.round((m.x-overlay.photoItem.x)/overlay.scaleX)))}
  function py(m){return Math.min(w.ih,Math.max(0,Math.round((m.y-overlay.photoItem.y)/overlay.scaleY)))}
  onPressed:m=>{
    workspace.forceActiveFocus()
    initial=w.numbers.slice();ax=px(m);ay=py(m)
    const x=m.x-frame.x,y=m.y-frame.y
    const l=Math.abs(x)<11,r=Math.abs(x-frame.width)<11,t=Math.abs(y)<11,b=Math.abs(y-frame.height)<11
    moveBox=false
    if((l||r)&&(t||b)){ax=initial[0]+(l?initial[2]:0);ay=initial[1]+(t?initial[3]:0)}
    else if(x>=0&&x<frame.width&&y>=0&&y<frame.height&&(initial[2]!==w.iw||initial[3]!==w.ih))moveBox=true
    else if(!overlay.photoItem.contains(mapToItem(overlay.photoItem,m.x,m.y)))m.accepted=false
  }
  onPositionChanged:m=>{
   if(!pressed)return
   const x=px(m),y=py(m)
   if(moveBox)w.numbers=[Math.max(0,Math.min(w.iw-initial[2],initial[0]+x-ax)),Math.max(0,Math.min(w.ih-initial[3],initial[1]+y-ay)),initial[2],initial[3]]
   else if(x!==ax&&y!==ay)w.numbers=[Math.min(x,ax),Math.min(y,ay),Math.abs(x-ax),Math.abs(y-ay)]
   w.edited=true
  }
  onCanceled:w.numbers=initial
 }
}