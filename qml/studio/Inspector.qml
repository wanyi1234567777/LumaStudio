import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs
import "Tools.js" as D
Rectangle {
 id:ins
 color:w.panel
 property bool advanced:false
 property bool graphOpen:w.height>=590
 property bool lightOpen:true
 property bool colorOpen:true
 property bool historyOpen:true
 readonly property var ops:D.tools[w.tool][2]
 Connections{target:w;function onOpChanged(){ins.advanced=false;scroll.contentY=0;enter.restart()}}
 Flickable{
  id:scroll;anchors.fill:parent;anchors.bottomMargin:actions.height;clip:true
  contentWidth:width;contentHeight:mainColumn.height+20;boundsBehavior:Flickable.StopAtBounds
  ScrollBar.vertical:ScrollBar{policy:scroll.contentHeight>scroll.height?ScrollBar.AsNeeded:ScrollBar.AlwaysOff}
  Column{
   id:mainColumn;x:19;y:w.compact?7:12;width:Math.max(230,ins.width-38)
   RowBar{
    height:25
    Btn{text:"直方图";sym:ins.graphOpen?"chevron-up":"chevron-down";size:13;px:13;onClicked:ins.graphOpen=!ins.graphOpen;hint:"展开或收起直方图"}
    Flex{}
    Repeater{model:["#ff6663","#30d99b","#479dff"];Rectangle{required property string modelData;width:6;height:6;radius:3;color:modelData;visible:!w.channel}}
    Btn{text:w.channel?"灰度":"RGB";px:12;hint:"切换 RGB / 灰度";onClicked:w.channel=1-w.channel}
    Icon{name:"chevron-down";side:13}
   }
   Histogram{visible:ins.graphOpen;width:parent.width;height:w.height<700?63:w.compact?87:115}
   Item{height:9;width:1}
   Rule{}
   Column{
    id:options;width:parent.width
    NumberAnimation{id:enter;target:options;property:"opacity";from:.58;to:1;duration:w.still?0:160}
    RowBar{
     height:w.compact?39:47;spacing:4
     T{text:D.names[w.op];px:16;bold:true}
     T{visible:layers.rows.length>0;text:w.marking?"新标注层":["resize","crop","transform","flip"].includes(w.op)?"整画布":"当前层";dim:true;px:11}
     Btn{sym:"circle-help";size:16;hint:D.tips[w.op];onClicked:w.help()}
     Flex{}
     Btn{sym:"rotate-ccw";size:14;text:"重置";px:12;onClicked:{w.select(w.op,false,w.mode);w.say("已重置参数")}}
    }
    RowBar{visible:ins.ops.length>1&&w.op!=="tone";height:36;spacing:4
     Repeater{model:ins.ops
      Btn{required property string modelData;Layout.fillWidth:true;Layout.preferredWidth:1;px:11;active:w.op===modelData
       text:({point:"点",line:"线",sobel:"Sobel",resize:"缩放",transform:"旋转",flip:"翻转",mean:"均值",gauss:"高斯",median:"中值",sharp:"锐化",tone:"调整",gray:"灰度",equal:"均衡",canny:"Canny",hough:"Hough",manual:"给定",global:"迭代",otsu:"Otsu",grow:"生长"})[modelData]||modelData
       onClicked:w.choose(modelData)}
     }
    }
    RowBar{visible:!!D.modes[w.op];height:42;spacing:3
     Repeater{model:D.modes[w.op]||[]
      Btn{required property int index;required property string modelData;text:modelData;px:12;active:index===w.mode;Layout.fillWidth:true;Layout.preferredWidth:1;onClicked:w.choose(w.op,false,index)}
     }
    }
    RowBar{visible:w.op==="resize";height:34
     T{text:"锁定宽高比";px:12} Flex{} Toggle{checked:w.locked;onClicked:{w.locked=checked;if(checked)w.change(0,w.numbers[0])}}
    }
    RowBar{visible:w.op==="transform";height:34
     Repeater{model:[-90,90,180];Btn{required property int modelData;text:modelData+"°";Layout.fillWidth:true;onClicked:w.change(0,modelData)}}
    }
    Repeater{model:w.params
     Column{
      required property var modelData;required property int index;width:options.width
      RowBar{
       visible:w.op==="tone"&&(index===0||index===4)
       height:index===4?38:27
       Icon{name:index===0?"sun":"palette";side:16}
       T{text:index===0?"光线":"色彩";bold:true}
       Flex{}
       Btn{sym:(index===0?ins.lightOpen:ins.colorOpen)?"chevron-up":"chevron-down";size:15;hint:"展开或收起";onClicked:{if(index===0)ins.lightOpen=!ins.lightOpen;else ins.colorOpen=!ins.colorOpen}}
      }
      RowBar{visible:w.op==="morph"&&[2,3,5].includes(index);height:36;spacing:2
       property int pos:index
       Repeater{model:parent.pos===2?["矩形","十字","椭圆"]:parent.pos===3?["灰度","二值"]:["亮前景","暗前景"]
        Btn{required property int index;required property string modelData;Layout.fillWidth:true;text:modelData;px:12;active:w.numbers[parent.pos]===index;onClicked:w.change(parent.pos,index)}
       }
      }
      Param{spec:modelData;amount:Number(w.numbers[index]||0);visible:(w.op!=="morph"||index<2||index===4&&w.numbers[3]===1)&&(w.op!=="resize"||index!==2||w.locked)&&(w.op!=="tone"||(index<4?ins.lightOpen:ins.colorOpen));onEdit:n=>w.change(index,n)}
     }
    }
    Column{visible:w.op==="hough"&&w.live;width:parent.width;spacing:4
      property var report:w.result.report||({})
      RowBar{height:34
       T{text:"绘制叠加";px:12}Toggle{checked:w.overlay;onClicked:{w.overlay=checked;w.pending=true;w.update()}}
       Flex{}
       Btn{text:"导出坐标";soft:true;px:12;enabled:!w.invalid&&!w.busy&&!timer.running&&!!parent.parent.report.header;onClicked:coords.open()}
      }
      FileDialog{id:coords;fileMode:FileDialog.SaveFile;defaultSuffix:"csv";nameFilters:["坐标 (*.csv)"];onAccepted:{
        const r=w.result.report
        w.say(backend.save(selectedFile,[r.header].concat(r.objects).join("\n"))?"坐标已导出":"写入失败")
      }}
      T{width:parent.width;px:12;color:w.accent;text:w.busy?"检测中…":(parent.report.count??0)+" 个   ·   "+w.result.pw+" × "+w.result.ph+"   "+(parent.report.header||"")}
      ListView{width:parent.width;height:Math.min(88,count*22);clip:true;model:parent.report.objects||[];ScrollBar.vertical:ScrollBar{}
       delegate:T{required property string modelData;height:22;text:modelData;px:12}
      }
    }
    Column{
     visible:["manual","global","otsu","grow"].includes(w.op);width:parent.width;spacing:4
     property var r:w.result.report||({})
     Btn{text:"生成选区";width:parent.width;enabled:w.pending&&!w.busy;onClicked:{let step=w.snapshot();w.edited=false;w.select("select");layers.act("threshold",{step:step})}}
     RowBar{height:34;visible:w.op==="grow"
      T{text:w.sx<0?"请先选种子":"种子  ("+(parent.parent.r.x??"–")+", "+(parent.parent.r.y??"–")+")    灰度 "+(parent.parent.r.gray??"–");px:12}
      Flex{} Btn{text:"清除";px:12;onClicked:{w.sx=-1;w.pending=false;w.edited=false;w.update()}}
     }
     T{width:parent.width;px:12;color:w.accent;wrapMode:Text.Wrap;elide:Text.ElideNone
      text:w.busy?"计算中…":parent.r.method!==w.op||!w.live?"":(w.op==="grow"?"区域":"阈值 "+parent.r.threshold+"   ·   前景")+"  "+parent.r.pixels+" px"+(w.op==="global"?"\n初值 "+parent.r.start+"   ·   "+parent.r.iterations+" 次":"")+(parent.r.reason?"   "+parent.r.reason:"")}
    }
    TextField{
     maximumLength:256;visible:w.op==="text";width:parent.width;height:34;color:w.ink;text:w.label
     background:Rectangle{color:w.field;radius:7;border.color:w.line}
     onTextEdited:{w.label=text;w.styleChanged()}
    }
    RowBar{height:46;visible:w.op==="draw"||w.op==="text"
     T{text:"颜色"}Flex{}
     Repeater{model:["#ffffff","#ffd452","#ff5848","#53ceff","#122033"]
      Rectangle{required property string modelData;width:24;height:24;radius:12;color:modelData;border.width:2;border.color:w.mark===modelData?w.accent:w.line
       MouseArea{anchors.fill:parent;onClicked:{w.mark=modelData;w.styleChanged()}}
      }
     }
    }
    Column{visible:w.marking;width:parent.width
     RowBar{height:33
      T{text:"标注对象  "+w.objects.length;bold:true;px:12}Flex{}
      Btn{text:"新建";px:12;onClicked:w.choose(w.op,false,w.mode)}
      Btn{text:"删除";px:12;enabled:!!w.shape&&w.objects.some(h=>h.object.id===w.shape.id);onClicked:w.deleteObject()}
     }
     T{visible:!!w.shape;px:11;dim:true;text:w.shape?"("+w.shape.x+", "+w.shape.y+")   →   ("+w.shape.ex+", "+w.shape.ey+")   px":""}
     Repeater{model:ins.visible&&w.marking?w.objects:[]
      Btn{required property var modelData;required property int index;width:parent.width;px:12
       active:w.shape?.id===modelData.object.id
       text:(index+1)+"    "+(modelData.key==="text"?modelData.label.slice(0,12):D.modes.draw[modelData.mode])
       onClicked:w.loadObject(modelData)}
     }
    }
    T{visible:w.invalid;color:"#f06958";text:w.op==="text"?"请输入有效文字，字符模式仅限一个字":w.op==="resize"||w.rotationTooLarge?"输出不得超过 5000 万像素":w.op==="canny"||!w.mode?"低阈值必须小于高阈值":"最小半径必须小于最大半径";height:32}
    T{visible:w.op!=="tone";width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;topPadding:12;bottomPadding:18;dim:true;px:12;text:D.tips[w.op]||""}
    Item{width:1;height:w.compact?6:10}
    Rule{}
    RowBar{visible:w.op==="tone";height:38
     Btn{sym:ins.advanced?"chevron-down":"chevron-right";size:15;text:"高级参数";px:12;onClicked:ins.advanced=!ins.advanced}
     Flex{}
    }
    RowBar{visible:ins.advanced&&w.op==="tone";height:38
      Btn{text:"灰度与反色";soft:true;px:12;onClicked:w.choose("gray")}
      Btn{text:"直方图均衡";soft:true;px:12;onClicked:w.choose("equal")}
    }
    T{visible:w.op==="tone"&&ins.advanced;text:D.tips.tone;width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;dim:true;px:12;topPadding:8;bottomPadding:8}
   }
   Item{height:Math.max(8,scroll.height-options.y-options.height-116);width:1}
   Rule{}
   RowBar{
    height:34
    Icon{name:"history";side:16}
    T{text:"历史记录";bold:true}
    Flex{}
    Btn{sym:"trash-2";visible:w.hist.length>0;size:14;hint:"清除历史";onClicked:w.dialog="clear"}
    Btn{sym:ins.historyOpen?"chevron-up":"chevron-down";size:15;onClicked:ins.historyOpen=!ins.historyOpen;hint:"展开或收起历史记录"}
   }
   Column{visible:ins.historyOpen;width:parent.width
    Repeater{
     model:ins.visible&&ins.historyOpen?w.hist.length+1:0
     Item{
      required property int index
      width:parent.width;height:24
      RowBar{height:24
       Icon{name:index?"sliders-horizontal":"image";side:14;ink:w.muted}
       T{text:index?(w.hist[index-1]?.removed?"删除标注":w.hist[index-1]?.title||D.names[w.hist[index-1]?.key]||""):"打开图像";px:12;dim:true}
       Flex{}
       T{text:index===0?"原图":index===w.cursor?"当前":"";px:11;color:index===w.cursor&&!w.pending?w.accent:w.muted}
      }
      MouseArea{anchors.fill:parent;onClicked:w.jump(index)}
     }
    }
    RowBar{visible:w.pending;height:24
     Icon{name:D.tools[w.tool][0];side:14;ink:w.accent}
     T{text:D.names[w.op];color:w.accent;px:12}
     Flex{}
     T{text:w.live?"预览中":"已暂停";color:w.accent;px:11}
    }
   }
  }
 }
 Column{
  id:actions;width:Math.max(230,ins.width-38);x:19;anchors.bottom:parent.bottom
  Rule{}
  RowBar{height:43
   Icon{name:"eye";side:16} T{text:"实时预览";px:12} Flex{}
   Toggle{checked:w.live;onClicked:{w.live=checked;w.update()}}
  }
  Item{height:32;width:parent.width
   Rectangle{id:buttonsBase;anchors.fill:parent;color:w.panel}
   Surface{id:buttonTexture;substrate:buttonsBase}
   RowLayout{anchors.fill:parent;spacing:12
   Btn{surface:buttonTexture;text:"取消";soft:true;Layout.fillWidth:true;onClicked:{w.cancelDraft();w.say("已恢复应用前的画面")}}
   Btn{surface:buttonTexture;objectName:"apply";text:"应用";filled:true;Layout.fillWidth:true;enabled:w.pending&&!w.invalid&&(w.op!=="hough"||w.overlay);onClicked:w.apply()}}
  }
  Item{width:1;height:14}
 }
}
