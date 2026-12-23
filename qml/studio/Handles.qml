import QtQuick
import "Placement.js" as Place
Item {
 id:box
 required property Item photo
 readonly property real unit:photo.width/Math.max(w.iw,1)
 readonly property var points:Place.frame(layers.placement,layers.bounds,unit)
 visible:points.length===5&&!w.hold
 x:photo.x;y:photo.y;width:photo.width;height:photo.height
 Repeater{
  model:box.visible?5:0
  Item{
   required property int index
   readonly property var a:box.points[index]||[0,0]
   readonly property var b:index===4?box.points[0]&&[(box.points[0][0]+box.points[1][0])/2,(box.points[0][1]+box.points[1][1])/2]||a:box.points[(index+1)%4]||a
   x:a[0]*box.unit;y:a[1]*box.unit
   Rectangle{
    y:-1;height:2;width:Math.hypot(b[0]-a[0],b[1]-a[1])*box.unit
    transformOrigin:Item.Left;rotation:Math.atan2(b[1]-a[1],b[0]-a[0])*180/Math.PI
    color:"#1587f3"
    Rectangle{height:1;width:parent.width;color:"#deffffff"}
   }
   Rectangle{
    width:index===4?16:12;height:width;radius:index===4?8:3;x:-width/2;y:x
    border.color:"#096ed0";border.width:2;color:"white"
    Rectangle{visible:index===4;anchors.centerIn:parent;width:6;height:6;radius:3;color:"#096ed0"}
   }
  }
 }
 Rectangle{visible:layers.guides[0]!==null;x:(layers.guides[0]||0)*box.unit;width:1;height:box.height;color:"#1eead5"}
 Rectangle{visible:layers.guides[1]!==null;y:(layers.guides[1]||0)*box.unit;height:1;width:box.width;color:"#1eead5"}
}
