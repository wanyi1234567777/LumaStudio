import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
RowLayout {
 id:row
 property var spec
 property real amount
 property int ticks: spec[3]<1?(spec[3]<.1?2:1):0
 property bool signedValue:spec[1]<0
 property bool error:false
 signal edit(real n)
 function focusNumber(){box.forceActiveFocus();box.selectAll()}
 width:parent.width; height:w.compact?29:34;spacing:10
 T {text:row.spec[0];px:12;Layout.preferredWidth:Math.max(45,implicitWidth)}
 Slider{
  id:s;objectName:'slider-'+row.spec[0];Layout.fillWidth:true;Layout.minimumWidth:60;Layout.preferredHeight:26
  from:row.spec[1];to:row.spec[2];stepSize:row.spec[3];value:row.amount
  snapMode:Slider.SnapAlways
  leftPadding:6;rightPadding:6
  Accessible.name:row.spec[0]
  onMoved:row.edit(Number(value.toFixed(row.ticks)))
  TapHandler{onDoubleTapped:row.edit(row.spec[4])}
  background:Rectangle{
   x:s.leftPadding;y:(s.height-height)/2;width:s.availableWidth;height:3;radius:2
   color:w.track
   Rectangle {visible:row.spec[0]==="色温"||row.spec[0]==="饱和度";anchors.fill:parent;radius:2
    gradient:Gradient{
      orientation:Gradient.Horizontal
      GradientStop{position:0;color:row.spec[0]==="色温"?"#3491fb":"#f67b5e"}
      GradientStop{position:.5;color:row.spec[0]==="色温"?"#efe9db":"#4acabc"}
      GradientStop{position:1;color:row.spec[0]==="色温"?"#f79f12":"#bc7aed"}
    }
   }
   Rectangle{visible:row.spec[0]!=="色温"&&row.spec[0]!=="饱和度";height:parent.height;color:"#2694ff";x:Math.min(s.position,row.signedValue?.5:0)*parent.width;width:Math.abs(s.position-(row.signedValue?.5:0))*parent.width}
   Rectangle{visible:row.signedValue;anchors.centerIn:parent;width:1;height:10;color:w.muted}
  }
  handle:Item{
   width:13;height:13;x:s.leftPadding+s.visualPosition*s.availableWidth-6.5;y:(s.height-height)/2
   Rectangle{anchors.fill:parent;radius:7;visible:w.legacy;color:"white"}
   Surface{id:rail;substrate:s.background;area:Qt.rect(-9,-9,s.background.width+18,21)}
   Lens{anchors.fill:parent;visible:!w.legacy;surface:rail;kind:3;warmth:s.hovered?1:0;pressure:(s.pressed||thumb.pressed)&&!w.reduce?1:0}
   Rectangle{anchors.fill:parent;color:"transparent";radius:8;border.color:s.visualFocus||s.pressed?w.accent:w.dark?"#81a8c9":"#476887";border.width:s.visualFocus?2:1}
   MouseArea{
    id:thumb;anchors.fill:parent;preventStealing:true;property real offset
    onPressed:m=>{offset=m.x-width/2;s.forceActiveFocus()}
    onPositionChanged:m=>{if(pressed){
     const u=Math.max(0,Math.min(1,(mapToItem(s,m.x,m.y).x-offset-s.leftPadding)/s.availableWidth))
     row.edit(Number(s.valueAt(u).toFixed(row.ticks)))
    }}
    onDoubleClicked:row.edit(row.spec[4])
   }
  }
 }
 TextInput{
  id:box;Layout.preferredWidth:51;Layout.preferredHeight:22
  horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter
  font.family:"Segoe UI";font.pixelSize:12;color:w.ink;selectByMouse:true;clip:true
  Accessible.name:row.spec[0]+"数值"
  readonly property string display:(row.signedValue&&row.amount>0?"+":"")+row.amount.toFixed(row.ticks)
  Binding on text{value:box.display;when:!box.activeFocus;restoreMode:Binding.RestoreNone}
  onActiveFocusChanged:if(activeFocus){canceled=false;selectAll()}
  property bool canceled:false
  onEditingFinished:{
    if(canceled){canceled=false;return}
    const n=Number(text)
    if(text.trim()===""||!isFinite(n)||n<s.from||n>s.to||Math.abs((n-s.from)/s.stepSize-Math.round((n-s.from)/s.stepSize))>.0001)
        w.say("有效范围 "+s.from+" 至 "+s.to+"，步长 "+s.stepSize)
    else if(n!==row.amount)row.edit(n)
    focus=false
  }
  Keys.onEscapePressed:{canceled=true;text=display;focus=false}
  Rectangle{z:-1;anchors.fill:parent;radius:5;color:w.field;border.color:box.activeFocus?w.accent:w.line}
 }
}
