import QtQuick
import QtQuick.Controls.Basic
AbstractButton {
 id:s
 checkable:true
 implicitWidth:35;implicitHeight:20
 background:Rectangle{
   radius:10;color:s.checked?"#1786fa":w.pressed
   border.color:s.visualFocus?w.accent:w.line
   Rectangle{x:s.checked?17:2;y:2;width:16;height:16;radius:8;color:"white"
     Behavior on x {NumberAnimation{duration:w.reduce?0:150;easing.type:Easing.OutCubic}}
   }
 }
}
