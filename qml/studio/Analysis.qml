import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs
Rectangle{
 id:a;color:w.base
 property bool measuring:false
 property bool exclude:false
 property bool eight:true
 property bool useMask:false
 property int threshold:128
 property int minimum:1
 property var data5:({})
 property int selected:-1
 function measure(){measuring=true;data5={};selected=-1;before=false;backend.objects(threshold,eight?8:4,minimum,exclude,useMask)}
 Connections{target:backend;function onObjectsReady(data){a.data5=data}}
 FileDialog{id:output;fileMode:FileDialog.SaveFile;defaultSuffix:"csv";nameFilters:["坐标 CSV (*.csv)"];onAccepted:w.say(backend.save(selectedFile,a.data5.csv)?"坐标已保存":"写入失败")}
 Connections{target:w;function onRevChanged(){a.sample=[];h.bucket=-1;a.data5={};a.measuring=false}}
 onBeforeChanged:{sample=[];h.bucket=-1}
 property bool before:false
 property var pageData:before?w.meta.original:w.result
 property var shown:[true,true,true]
 property bool linear:true
 property bool small:width<1060
 property var sample:[]
 property int px:0
 property int py:0
 RowLayout{
  anchors.fill:parent;spacing:0
  ColumnLayout{
   Layout.fillHeight:true;Layout.fillWidth:true;Layout.margins:a.small?12:24;spacing:15
   RowBar{
    T{text:"图像分析";bold:true;px:18}
    Flex{}
    Btn{text:"目标测量";active:a.measuring;enabled:!w.busy;onClicked:if(a.measuring)a.measuring=false;else{a.useMask=layers.area>=0;a.measure()}}
    Btn{text:"原图";visible:!a.measuring;active:a.before;onClicked:a.before=true}
    Btn{text:"可见合成";visible:!a.measuring;active:!a.before;onClicked:a.before=false}
   }
   Item{
    Layout.fillWidth:true;Layout.fillHeight:true
    Image{id:pic;smooth:!a.measuring;anchors.fill:parent;source:a.visible?w.frame(a.measuring&&a.useMask&&layers.area>=0?"mask":a.before?"original":"result"):"";cache:false;fillMode:Image.PreserveAspectFit}
    MouseArea{
     width:pic.paintedWidth;height:pic.paintedHeight;anchors.centerIn:parent;hoverEnabled:true
     Repeater{model:a.measuring?a.data5.items||[]:[]
      Rectangle{required property var modelData;required property int index
       x:modelData.x*parent.width/w.iw;y:modelData.y*parent.height/w.ih
       width:modelData.width*parent.width/w.iw;height:modelData.height*parent.height/w.ih
       color:a.selected===index?"#552ca8ff":"transparent";border.color:a.selected===index?"#2ca8ff":"#f49919";border.width:2
       MouseArea{anchors.fill:parent;onClicked:{a.selected=parent.index;list.positionViewAtIndex(a.selected,ListView.Contain)}}
      }
     }
     onPositionChanged:m=>{
      a.px=Math.floor(m.x/width*(a.before?w.meta.pw:w.result.pw))
      a.py=Math.floor(m.y/height*(a.before?w.meta.ph:w.result.ph))
      a.sample=backend.pixel(a.before,a.px,a.py)
      if(a.sample.length)h.bucket=Math.round(.299*a.sample[0]+.587*a.sample[1]+.114*a.sample[2])
     }
     onExited:h.bucket=-1
    }
   }
   RowBar{
    Icon{name:"crosshair";ink:w.muted}
    T{text:a.sample.length?"X  "+a.px+"    Y  "+a.py+"        RGB   "+a.sample.join("   "):"移动指针查看预览像素";dim:true;px:12}
    Flex{}
    T{text:(w.meta.ext||"")+"   "+(a.before?w.meta.pw:w.result.pw)+" × "+(a.before?w.meta.ph:w.result.ph);px:12;dim:true;visible:!a.small}
   }
  }
  Rectangle{
   Layout.preferredWidth:Math.min(parent.width*.46,570);Layout.fillHeight:true;color:w.panel
   Column{
    visible:a.measuring;width:parent.width-40;x:20;y:16;spacing:6
    RowBar{
     T{text:"连通目标";bold:true;px:16}Flex{}
     Btn{text:a.useMask?"选区":"可见合成";onClicked:{a.useMask=!a.useMask;a.measure()}}
     Btn{text:a.eight?"8 邻域":"4 邻域";onClicked:{a.eight=!a.eight;a.measure()}}
    }
    Param{spec:["阈值 ≥",1,255,1,128];amount:a.threshold;onEdit:n=>{a.threshold=n;a.data5={}}}
    Param{spec:["面积 ≥",1,99999,1,1];amount:a.minimum;onEdit:n=>{a.minimum=n;a.data5={}}}
    RowBar{Btn{text:"排除触边";active:a.exclude;onClicked:{a.exclude=!a.exclude;a.measure()}}Flex{}
     Btn{text:"测量";filled:true;onClicked:a.measure()}
     Btn{text:"导出 CSV";enabled:!!a.data5.csv;onClicked:output.open()}
    }
    T{text:a.data5.error||((a.data5.items?.length||0)+" 个目标    ·    "+(a.data5.total||0)+" px²");color:w.accent}
    T{text:"编号      面积 px²      质心 (x, y) px      外接框";dim:true;px:12}
    ListView{id:list;width:parent.width;height:Math.max(75,a.height-265);clip:true;model:a.data5.items||[];ScrollBar.vertical:ScrollBar{}
     delegate:Btn{required property int index;required property var modelData;width:list.width;active:index===a.selected;px:12
      text:(index+1)+"         "+modelData.area+"         ("+modelData.cx.toFixed(2)+", "+modelData.cy.toFixed(2)+")       "+modelData.width+"×"+modelData.height
      onClicked:a.selected=index}
    }
   }
   Flickable{
    visible:!a.measuring;anchors.fill:parent;clip:true;contentHeight:col.height+44;boundsBehavior:Flickable.StopAtBounds
    ScrollBar.vertical:ScrollBar{}
    Column{
     id:col;width:parent.width-44;x:22;y:22;spacing:15
     RowBar{
      T{text:"直方图";px:16;bold:true}
      Flex{}
      Btn{text:"RGB";active:!w.channel;onClicked:w.channel=0}
      Btn{text:"灰度";active:!!w.channel;onClicked:w.channel=1}
     }
     Histogram{id:h;width:parent.width;height:Math.max(150,Math.min(a.height*.33,310));expanded:true;linear:a.linear;visibleChannels:a.shown;dataSet:a.pageData?.bins||[]}
     RowBar{
      Repeater{model:["红","绿","蓝"]
       Btn{required property int index;required property string modelData;text:modelData;visible:!w.channel;fg:a.shown[index]?h.colors[index]:w.muted;active:a.shown[index]
        onClicked:{let s=a.shown.slice();s[index]=!s[index];a.shown=s}}
      }
      Flex{}
      Btn{text:a.linear?"线性计数":"平方根";px:12;sym:"chart-column";onClicked:a.linear=!a.linear}
     }
     Rule{}
     T{text:"灰度统计";bold:true;px:15}
     Repeater{model:["指标","平均值","标准差","最小值","最大值","信息熵  / bit","清晰度"]
      RowBar{required property int index;required property string modelData;height:22
       T{text:modelData;Layout.fillWidth:true;dim:true;px:12}
       T{text:!index?"原图":Number(w.meta.original?.metrics[index-1]||0).toFixed(2);Layout.preferredWidth:Math.max(65,col.width*.23);horizontalAlignment:Text.AlignRight;dim:true}
       T{text:!index?"处理结果":Number(w.result.metrics?.[index-1]||0).toFixed(2);Layout.preferredWidth:Math.max(65,col.width*.23);horizontalAlignment:Text.AlignRight;color:w.accent}
      }
     }
     Rule{}
     T{text:"统计尺寸  "+(a.before?w.meta.pw:w.result.pw)+" × "+(a.before?w.meta.ph:w.result.ph)+"  ·  "+(a.pageData?.bins?.[3]?.reduce((sum,n)=>sum+n,0)||0)+" 像素  ·  "+(w.busy?"更新中":w.result.full?"全尺寸":"代理")+"   /   清晰度为拉普拉斯方差。";dim:true;px:12;wrapMode:Text.Wrap;width:parent.width;elide:Text.ElideNone}
    }
   }
  }
 }
}
