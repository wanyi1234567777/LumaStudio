import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Dialogs
Rectangle{
 id:b;color:w.base
 property int noise:24
 property real sigma:1.5
 property real gain:1.2
 property bool pair:false
 property bool region:false
 onRegionChanged:clear()
 property url refFile
 property url testFile
 property int method:0
 property bool computing:false
 property string error:""
 property var rows:[]
 property var info:({})
 property int cycle:0
 property int selected:2
 readonly property var names:({baseline:"测试基线",mean:"均值",gauss:"高斯",median:"中值",sharp:"锐化"})
 readonly property var row:rows[selected]
 readonly property real peak:Math.max(1,...rows.map(r=>isFinite(r.psnr)?r.psnr:0))
 function name(f){return decodeURIComponent(f.toString().split("/").pop())}
 function reset(){region=false;clear();refFile="";testFile="";pair=false}
 function clear(){backend.cancelBatch();computing=false;rows=[];info={};error=""}
 function requestRefresh(){if(!rows.length&&!computing&&!pair)refresh()}
 function refresh(){
    clear()
    if(!visible||w.current<0)return
    if(pair&&!testFile.toString()){error="请载入已配准的测试图";return}
    computing=true
    const d=w.docs[w.current],external=!!refFile.toString()
    backend.runBatch(external?refFile:d.url,external?"":d.version,pair?testFile:"",["mean","gauss","median"][method],noise,sigma,gain,region)
 }
 function setRef(f){clear();refFile=f}
 onVisibleChanged:if(!visible&&computing)clear()
 Connections{
   target:backend
   function onMeasured(data,meta,msg){b.computing=false;b.info=meta;b.error=msg;b.cycle++;b.rows=data}
   function onExported(msg){w.saving=false;b.error=msg;w.say(msg||"已导出 CSV 与同名 PNG 目录")}
 }
 FileDialog{id:testPicker;nameFilters:["图片 (*.png *.jpg *.jpeg *.bmp)"];onAccepted:{b.clear();b.testFile=selectedFile}}
 Rectangle{
  id:settings;width:w.width<950?246:298;height:parent.height;color:w.panel
  Flickable{
   anchors.fill:parent;anchors.bottomMargin:64;clip:true;contentHeight:controls.height+38;boundsBehavior:Flickable.StopAtBounds
   ScrollBar.vertical:ScrollBar{}
   Column{
    id:controls;x:19;y:19;width:parent.width-38;spacing:12
    T{text:"实验设置";bold:true;px:17}
    RowBar{spacing:4
     Btn{text:"固定噪声";active:!b.pair;Layout.fillWidth:true;onClicked:{b.clear();b.pair=false}}
     Btn{text:"配准图对";active:b.pair;Layout.fillWidth:true;onClicked:{b.clear();b.pair=true}}
    }
    Rule{}
    T{text:"干净参考图  /  "+(b.info.ref?.slice(0,10)||"未计算");dim:true;px:12}
    RowBar{
     T{text:b.refFile.toString()?b.name(b.refFile):w.filename+" · 原图";Layout.fillWidth:true}
     Btn{sym:"rotate-ccw";visible:!!b.refFile.toString();hint:"恢复当前原图";onClicked:b.setRef("")}
     Btn{sym:"folder-open";hint:"载入参考图";onClicked:w.chooseRef()}
    }
    T{text:"测试图  /  "+(b.info.test?.slice(0,10)||"未计算");dim:true;px:12}
    RowBar{visible:b.pair
     T{text:b.name(b.testFile)||"选择等尺寸测试图";Layout.fillWidth:true}
     Btn{sym:"folder-open";onClicked:testPicker.open();hint:"载入配准的测试图"}
    }
    T{visible:!b.pair;text:"参考图 + 高斯噪声   ·   种子 42"}
    Param{visible:!b.pair;spec:["噪声 σ",0,64,1,24];amount:b.noise;onEdit:n=>{b.noise=n;b.clear()}}
    Rule{}
    RowBar{
     Btn{text:"全图";active:!b.region;onClicked:b.region=false}
     Btn{text:"选区 ≥ 128";active:b.region;onClicked:b.region=true}
    }
    T{visible:b.region;text:"按选区统计 RGB，滤波使用完整邻域。";px:11;dim:true}
    T{text:"平滑算法";bold:true}
    RowBar{spacing:3
     Repeater{model:["均值","高斯","中值"]
      Btn{required property int index;required property string modelData;text:modelData;Layout.fillWidth:true;active:index===b.method;onClicked:{b.method=index;b.clear()}}
     }
    }
    T{text:"反锐化掩模";bold:true}
    Param{spec:["高斯 σ",.1,10,.1,1.5];amount:b.sigma;onEdit:n=>{b.sigma=n;b.clear()}}
    Param{spec:["强度",0,4,.1,1.2];amount:b.gain;onEdit:n=>{b.gain=n;b.clear()}}
    T{text:"四档独立处理。高斯平滑与锐化共用 σ。镜像边界不重复端点，中值采用复制边界。";width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;dim:true;px:12;lineHeight:1.35}
   }
  }
  Item{anchors.bottom:parent.bottom;width:parent.width;height:64
   Rectangle{id:labBase;anchors.fill:parent;color:w.panel}
   Surface{id:labTexture;substrate:labBase}
   Btn{surface:labTexture;anchors.centerIn:parent;objectName:"runLab";text:b.computing?"取消计算":"运行对比实验";width:parent.width-38;filled:true;sym:b.computing?"x":"play";height:38
    enabled:!b.pair||!!b.testFile.toString()
    onClicked:if(b.computing)b.clear();else b.refresh()}
  }
 }
 Flickable{
  id:view;anchors.left:settings.right;anchors.right:parent.right;height:parent.height;clip:true
  contentWidth:Math.max(580,width);contentHeight:report.height+42;boundsBehavior:Flickable.StopAtBounds
  ScrollBar.vertical:ScrollBar{} ScrollBar.horizontal:ScrollBar{}
  Column{
   id:report;x:22;y:18;width:view.contentWidth-44;spacing:14
   RowBar{
    T{text:"平滑与锐化对比"+(b.region?"   /   选区 "+(b.info.samples||0)+" px²":"");bold:true;px:19;Layout.fillWidth:true}
    Btn{text:"导出 CSV + PNG";sym:"share";soft:true;enabled:b.rows.length>0;onClicked:w.exportCopy()}
   }
   T{visible:!!b.error;color:"#eb835d";text:b.error;width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone}
   T{text:b.computing?"全分辨率计算中…":!b.rows.length?"选择输入后运行实验，点击结果行检查图像。":"输入与输出   "+b.info.w+" × "+b.info.h+" px    /    RGB 8 位    /    峰值 255    /    "+(b.pair?"已配准图对":"高斯噪声 σ "+b.noise+"   ·   种子 42");px:13;dim:true;width:parent.width}
   Grid{
    width:parent.width;columns:4;spacing:12;visible:b.rows.length>0
    Repeater{model:["ref","test","output","diff"]
     Column{required property int index;required property string modelData
      width:(parent.width-36)/4;spacing:8
      Image{width:parent.width;height:Math.min(width*.68,b.height*.29);fillMode:Image.PreserveAspectFit;cache:false;source:b.rows.length&&b.visible?"image://studio/"+modelData+(index<2?"":b.selected)+"/"+b.cycle:""}
      T{text:["干净参考图","测试图",b.row?b.names[b.row.key]+(b.row.k?"   "+b.row.k+" × "+b.row.k:""):"","与参考的绝对差 ×4"][index];color:index===2?w.accent:w.muted;px:12;width:parent.width}
     }
    }
   }
   Rule{visible:b.rows.length>0}
   Column{width:parent.width;visible:b.rows.length>0;spacing:2
    Repeater{model:b.rows.length+1
     Rectangle{
      id:line;required property int index
      property var r:b.rows[index-1]
      width:parent.width;height:w.height<760?28:32;radius:6;color:index===b.selected+1?w.pick:hit.containsMouse?w.hover:"transparent"
      Row{anchors.fill:parent
       Repeater{model:line.r?[b.names[line.r.key],line.r.k?line.r.k+" × "+line.r.k:"—",line.r.mse.toFixed(3),isFinite(line.r.psnr)?line.r.psnr.toFixed(4):"+∞",line.r.k?line.r.ms.toFixed(2):"—"]:["算法","邻域","MSE","PSNR / dB","滤波 / ms"]
        T{required property string modelData;width:Math.min(118,parent.width*.15);text:modelData;dim:!line.r;px:12;height:parent.height;horizontalAlignment:Text.AlignHCenter}
       }
       Item{width:parent.width-5*Math.min(118,parent.width*.15);height:parent.height
        T{visible:!line.r;text:"PSNR / dB    ·    从零起算";dim:true;px:12;height:parent.height;width:parent.width}
        Rectangle{visible:!!line.r&&isFinite(line.r.psnr);anchors.verticalCenter:parent.verticalCenter;radius:4;height:9;width:visible?(parent.width-15)*line.r.psnr/b.peak:0;color:line.index===1?w.muted:line.index<=5?w.accent:w.dark?"#53cda8":"#008464"}
       }
      }
      MouseArea{id:hit;anchors.fill:parent;enabled:!!line.r;hoverEnabled:true;onClicked:b.selected=line.index-1}
     }
    }
   }
   T{visible:b.rows.length>0;dim:true;px:12;width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;text:"点击任意行查看输出。单次滤波计时不含解码和指标计算。+∞ 表示完全一致，不绘制柱条。"}
  }
 }
}
