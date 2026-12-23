import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
Item{
 id:home
 readonly property bool small:width<930||height<570
 Item{
  id:scenery;anchors.fill:parent
  Image{anchors.fill:parent;source:w.asset("Moraine.jpg");fillMode:Image.PreserveAspectCrop;verticalAlignment:Image.AlignTop;sourceSize.width:2560}
  Rectangle{anchors.fill:parent;gradient:Gradient{GradientStop{position:0;color:"#160a1620"}GradientStop{position:1;color:"#82102437"}}}
 }
 Item{
  id:island;anchors.left:parent.left;anchors.leftMargin:Math.max(28,parent.width*.066)
  y:(tray.y-height)/2;width:home.small?335:395;height:home.height<405?165:home.small?238:336
  Glass{scene:scenery;anchors.fill:parent;r:26;tint:w.dark?.56:.76}
  Column{
   anchors.centerIn:parent;width:parent.width-64;spacing:home.height<405?5:home.small?8:15
   Image{visible:home.height>=405;source:"qrc:/assets/B.svg";sourceSize.width:home.small?42:62;sourceSize.height:width;fillMode:Image.PreserveAspectFit}
   T{text:"Luma Studio";font.family:"Segoe UI";px:home.small?28:36;bold:true}
   T{text:"图像处理与机器视觉实验平台";px:14}
   Item{height:home.small?0:7;width:1}
   RowBar{
    Btn{text:"打开图片";sym:"folder-open";filled:true;Layout.fillWidth:true;Layout.preferredHeight:40;onClicked:w.openFiles()}
    Btn{text:"快速开始";sym:"arrow-right";soft:true;Layout.fillWidth:true;Layout.preferredHeight:40;onClicked:if(w.docs.length)w.openDoc(0);else w.openFiles()}
   }
   T{text:"拖入 JPG、PNG 或 BMP 图片即可开始";px:12;dim:true}
  }
 }
 Rectangle{
  id:tray;width:parent.width;height:home.small?136:Math.min(245,home.height*.32)
  anchors.bottom:parent.bottom;color:w.panel
  Column{width:parent.width*.868;anchors.horizontalCenter:parent.horizontalCenter;anchors.verticalCenter:parent.verticalCenter;spacing:home.small?5:14
   RowBar{
    T{text:w.recent.length?"最近打开":"示例图片";bold:true;px:15}
    Flex{}
    Btn{text:"快捷键";sym:"keyboard";px:12;onClicked:w.dialog="keys"}
    Btn{text:"关于";sym:"info";px:12;onClicked:w.dialog="about"}
   }
   Row{
    width:parent.width;spacing:16
    Repeater{model:w.recent.length?w.recent.slice(0,5).map(u=>({url:u,title:decodeURIComponent(u.split("/").pop())})):w.docs.slice(0,5)
     Column{
      required property var modelData;required property int index
      width:(parent.width-64)/5;spacing:home.small?3:8
      Rectangle{
       width:parent.width;height:home.small?58:tray.height-116;radius:9;color:w.base
       Image{asynchronous:true;source:!home.visible?"":modelData.project?(w.rev&&w.docs[index]?.version?"image://studio/thumb"+w.docs[index].version+"/0":""):modelData.url;anchors.fill:parent;sourceSize.width:560;fillMode:Image.PreserveAspectFit}
       Rectangle{anchors.fill:parent;color:"transparent";border.width:2;border.color:hit.containsMouse?w.accent:"transparent";radius:7}
       MouseArea{id:hit;anchors.fill:parent;hoverEnabled:true;onClicked:w.recent.length?w.add(modelData.url):w.openDoc(index)}
      }
      T{text:modelData.title;width:parent.width;px:12}
     }
    }
   }
  }
 }
}
