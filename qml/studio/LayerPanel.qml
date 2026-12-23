import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs
Rectangle{
 id:panel5;color:w.panel;clip:true
 property var itemData:layers.current
 property string tab:"edit"
 property bool advanced:false
 property int insertAt:-1
 property real scrollBy:0
 Timer{interval:30;repeat:true;running:panel5.scrollBy!==0
  onTriggered:body.contentY=Math.max(0,Math.min(body.contentHeight-body.height,body.contentY+panel5.scrollBy))
 }
 property int alpha:100
 function syncRows(){
  if(!visible)return
  driver.log("syncRows")
  const count=Math.max(1,layers.rows.length)
  while(layerList.count>count)layerList.remove(layerList.count-1)
  for(let i=0;i<count;i++){
   const row=layers.rows[i]||panel5.itemData
   const code=JSON.stringify(row)
   if(i>=layerList.count)layerList.append({slot:row,code:code})
   else if(layerList.get(i).code!==code)layerList.set(i,{slot:row,code:code})
  }
  driver.log("syncedRows")
 }
 onVisibleChanged:if(visible)syncRows()
 Connections{target:w;function onRevChanged(){if(!layers.draft&&!layers.commit)panel5.reset()}}
 function reset(){alpha=itemData.alpha}
 function changeTransform(){layers.preview("transform",{scale:100,angle:0,opacity:alpha})}
 Connections{target:layers;function onActiveChanged(){panel5.reset()}function onModeChanged(){body.contentY=0;panel5.tab="edit";panel5.reset()}}
 Rectangle{id:header;width:parent.width;height:75;color:w.panel
  RowLayout{anchors{top:parent.top;left:parent.left;right:parent.right;margins:10}
   Repeater{model:["修图","图层","历史"]
    Btn{required property int index;required property string modelData;Layout.fillWidth:true;active:panel5.tab===["edit","stack","history"][index];text:modelData
     onClicked:{panel5.tab=["edit","stack","history"][index];body.contentY=0}}
   }
  }
  T{x:15;y:46;width:parent.width-30;px:12;color:w.accent;text:layers.focusLayer.name.slice(0,10)+(layers.refining?"  /  精细修边   ·   ":layers.mode==="maskStroke"?"  /  蒙版   ·   ":"  /  图像   ·   ")+(layers.area<0?"无选区":layers.area+" px²")}
  Rule{anchors.bottom:parent.bottom}
 }
 Flickable{
  id:body;anchors{top:header.bottom;bottom:foot.top;left:parent.left;right:parent.right}
  clip:true;contentWidth:width;contentHeight:column.height+24;boundsBehavior:Flickable.StopAtBounds
  ScrollBar.vertical:ScrollBar{}
  Column{id:column;x:14;y:10;width:Math.max(246,body.width-28);spacing:9
   Column{visible:panel5.tab==="edit"&&layers.refining;width:parent.width;spacing:7
    T{width:parent.width;bold:true;text:(layers.draft?.action==="isolate"?"抠图选区 → 新主体":"图层蒙版")+"   ·   "+Math.round(work.ratio*100)+"%"}
    T{width:parent.width;px:12;color:w.accent;text:(w.busy?"原尺寸精算中":"原尺寸就绪")+"   /   "+["直接补回","直接擦除","恢复进入时蒙版"][layers.brushMode]+"   "+(layers.draft?.strokes?.length||0)+" 笔"}
    Grid{columns:4;spacing:4
     Repeater{model:["原图","叠色","蒙版","棋盘","黑底","白底","合成"]
      Btn{required property int index;required property string modelData
       width:(column.width-12)/4;height:29;text:modelData;px:12;active:layers.proofMode===index;onClicked:layers.viewProof(index)}
     }
     Btn{text:"按住比较";px:11;height:29;width:(column.width-12)/4;onPressedChanged:layers.before=pressed}
    }
    RowBar{spacing:4
     Repeater{model:["补回","擦除","局部恢复"];Btn{required property int index;required property string modelData
      Layout.fillWidth:true;text:modelData;active:layers.brushMode===index;px:12;onClicked:{layers.brushMode=index;layers.minus=index===1}}}
    }
    Param{spec:["笔径 px",1,500,1,8];amount:layers.diameter;onEdit:n=>layers.diameter=n}
    RowBar{spacing:4
     Btn{text:"撤销一笔";enabled:!!layers.draft?.strokes?.length;onClicked:layers.undoLast()}
     Btn{text:"重做";enabled:layers.redoInk.length>0;onClicked:layers.redoLast()}
     Flex{}
     Btn{text:"参数归零";onClicked:layers.propose({guide:0,shift:0,smooth:0,feather:0})}
    }
    Rule{}
    Repeater{model:[["颜色引导",0,100,1,0,"guide"],["移边 px",-8,8,1,0,"shift"],["平滑 px",0,5,1,0,"smooth"],["羽化 px",0,12,1,0,"feather"]]
     Param{required property var modelData;spec:modelData;amount:layers.refining?layers.draft[spec[5]]||0:0;onEdit:n=>{let opt={};opt[spec[5]]=n;layers.propose(opt)}}
    }
    Param{spec:["硬度",0,100,1,85];amount:layers.hardness;onEdit:n=>layers.hardness=n}
    Param{spec:["笔强度",1,100,1,100];amount:layers.strength;onEdit:n=>layers.strength=n}
    T{width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;dim:true;px:12;text:"从原蒙版移边、平滑、羽化后按局部颜色细化。手修最后叠加。"+(layers.draft?.action==="isolate"?"确定标签受保护。应用后在图层蒙版继续修改。":"检查底仅供查看。")}
    Btn{width:parent.width;text:"重置参数和笔画";onClicked:{layers.redoInk=[];layers.propose({strokes:[],shift:0,guide:0,feather:0,smooth:0})}}
   }
   Column{visible:panel5.tab==="edit"&&layers.backdrop;width:parent.width;spacing:8
    T{text:"预览新图片背景";bold:true}
    T{width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;px:12;text:"将隐藏原背景与旧底图，新背景插在最上方可见主体下。适应可能留出透明区域。"}
    RowBar{Btn{text:"适应";active:layers.fitBackground;onClicked:{layers.fitBackground=true;layers.propose({fitImage:true})}}
     Btn{text:"填充";active:!layers.fitBackground;onClicked:{layers.fitBackground=false;layers.propose({fitImage:false})}}}
   }
   Column{visible:panel5.tab==="edit"&&!layers.refining&&!layers.backdrop;width:parent.width;spacing:7
    Btn{visible:layers.mode==="fix"&&layers.area>0||layers.mode==="maskStroke"&&!!layers.current.mask||layers.mode==="move"&&!!layers.current.mask&&!layers.placement
     text:"精细修边";width:parent.width;soft:true;enabled:!w.busy;onClicked:layers.startRefine()}
    RowBar{visible:layers.mode==="move"&&!layers.placement;spacing:5
     Btn{text:"变换";hint:"用四角与旋转柄或输入数值";filled:true;Layout.fillWidth:true;enabled:!w.busy;onClicked:{layers.startPlace();body.contentY=0}}
     Btn{text:layers.autoPick?"自动选层 · 开":"自动选层 · 关";active:layers.autoPick;onClicked:layers.autoPick=!layers.autoPick}
    }
    Column{visible:!!layers.placement;width:parent.width;spacing:5
     T{text:"变换  /  相对起始中心";bold:true}
     T{width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;px:12;dim:true;text:"拖角等比缩放，拖圆点旋转。Shift 吸附 15°，Ctrl 暂停对齐。"}
     Repeater{model:[["水平 px",-10000,10000,.01,0,"dx"],["垂直 px",-10000,10000,.01,0,"dy"],["缩放 %",.01,1000,.01,100,"scale"],["旋转 °",-180,180,.01,0,"angle"]]
      Param{required property var modelData;spec:modelData;amount:layers.placement?layers.placement[spec[5]]:spec[4];onEdit:n=>layers.setPlace(spec[5],n)}
     }
     T{px:12;color:w.accent;text:w.busy?"原尺寸精算中":layers.grab?"快速预览":"Enter 应用  ·  Esc 取消"}
    }
    RowBar{visible:layers.fixing&&layers.current.role==="patch";spacing:4
     Btn{text:"按住看修复前";px:12;enabled:!w.busy&&layers.current.shown
      onPressedChanged:if(pressed)backend.beforeRepair(layers.active);else backend.endCompare()}
     Btn{text:layers.current.shown?"隐藏补丁":"显示补丁";px:12;onClicked:layers.act("show")}
    }
    T{visible:layers.mode==="fix"||layers.mode==="cut";width:parent.width;elide:Text.ElideNone;wrapMode:Text.Wrap;px:12;color:w.accent
     text:layers.mode==="cut"?"沿主体拖框，框外留一圈背景。":layers.area===0?"未选中主体。请重新框选或改用涂选。":"保留 / 去除会重算分割。精细修边可直接画蒙版。"}
    RowBar{visible:layers.mode==="fix";spacing:2
     Btn{text:"保留";active:!layers.minus;onClicked:layers.minus=false}
     Btn{text:"去除";active:layers.minus;onClicked:layers.minus=true}
     Btn{text:"撤销";enabled:w.cursor>0||!!layers.commit;onClicked:layers.undoLast()}
     Btn{text:"重框";hint:"清除选区并重新框选";onClicked:if(!layers.readOnly){layers.act("clear");layers.mode="cut"}}
    }
    Param{visible:layers.mode==="fix";spec:["笔径 px",1,500,1,32];amount:layers.diameter;onEdit:n=>layers.diameter=n}
    RowBar{visible:layers.area>=0&&!layers.maskView;spacing:3
     Repeater{model:["叠色","黑白","轮廓","原图"];Btn{required property int index;required property string modelData;Layout.fillWidth:true;active:layers.displayMode===index;px:12;text:modelData;onClicked:layers.displayMode=index}}
    }
    RowBar{visible:!layers.placement&&!layers.cutting;spacing:4
     Btn{text:"矩形选区";Layout.fillWidth:true;active:layers.mode==="rect";onClicked:layers.enter("rect")}
     Btn{text:"移动图层";Layout.fillWidth:true;active:layers.mode==="move";onClicked:layers.enter("move")}
    }
    Grid{visible:!layers.placement&&!layers.cutting;columns:4;spacing:4;width:parent.width
     Repeater{model:[["cut","智能抠图"],["fix","修正"],["lasso","套索"],["wand","魔棒"],["brush","涂选"],["maskStroke","蒙版"],["paint","涂鸦"],["erase","橡皮擦"],["remove","消除笔"],["stamp","仿制图章"],["heal","修复画笔"],["local","局部调整"]]
      Btn{required property var modelData;width:(column.width-12)/4;height:29;text:modelData[1];px:12;active:layers.mode===modelData[0];onClicked:layers.enter(modelData[0])}
     }
    }
    Column{width:parent.width;visible:layers.mode==="cut"||layers.mode==="fix";spacing:4
     RowBar{spacing:3
      Btn{text:"只保留主体";filled:true;enabled:layers.area>0;onClicked:layers.act("keep",{feather:layers.feather})}
      Flex{}
      Btn{text:"高级参数";active:panel5.advanced;onClicked:panel5.advanced=!panel5.advanced}
     }
     Column{width:parent.width;visible:panel5.advanced
      T{text:"GrabCut · 全尺寸   羽化用于只保留主体";dim:true;px:11}
      Param{spec:["迭代",1,6,1,3];amount:layers.iterations;onEdit:n=>layers.iterations=n}
      Param{spec:["扩展 px",-15,15,1,0];amount:layers.grow;onEdit:n=>layers.grow=n}
      Param{spec:["平滑",0,5,1,0];amount:layers.smooth;onEdit:n=>layers.smooth=n}
      Param{spec:["羽化 px",0,20,1,1];amount:layers.feather;onEdit:n=>layers.feather=n}
      Btn{text:"更新边缘";soft:true;onClicked:layers.act("edge",{grow:layers.grow,smooth:layers.smooth})}
     }
    }
    T{visible:!layers.placement&&["move","rect"].includes(layers.mode);width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;dim:true;px:12;text:layers.mode==="move"?"拖动摆放，方向键微调。下方换底后可导出。原背景的透明洞不会自动补全。":"在照片上拖出矩形，再分离主体与背景。"}
    Column{width:parent.width;visible:["rect","lasso","wand","brush"].includes(layers.mode);spacing:3
     RowBar{spacing:3;Repeater{model:["替换","相加","相减","相交"];Btn{required property int index;required property string modelData;Layout.fillWidth:true;text:modelData;px:12;active:index===layers.combine;onClicked:layers.combine=index}}}
     RowBar{spacing:3
      Btn{text:"全选";px:12;onClicked:layers.act("all")}
      Btn{text:"反选";px:12;onClicked:layers.act("invert")}
      Flex{}
      Btn{text:"整理选区";px:12;active:panel5.advanced;onClicked:panel5.advanced=!panel5.advanced}
     }
     Column{visible:panel5.advanced&&layers.mode==="rect";width:parent.width
      Repeater{model:[["左 X",0,w.iw-1,1,0],["上 Y",0,w.ih-1,1,0],["宽 px",1,w.iw,1,w.iw],["高 px",1,w.ih,1,w.ih]]
       Param{required property int index;required property var modelData;spec:modelData;amount:layers.dimensions[index];onEdit:n=>layers.sizeAt(index,n)}
      }
      Btn{text:"按尺寸选择";onClicked:layers.act("rect",{box:layers.dimensions.slice(),combine:layers.combine})}
     }
     Grid{visible:panel5.advanced;columns:4;spacing:3
      Repeater{model:["收缩","扩张","去点","补孔"];Btn{required property int index;required property string modelData;text:modelData;width:(column.width-10)/4;px:12;onClicked:layers.act("morph",{kind:index})}}
     }
    }
    Column{width:parent.width;visible:layers.mode==="wand"
     T{text:"当前层 RGB 各通道与点击位置差值 ≤ 容差";dim:true;px:11}
     Param{spec:["容差",0,255,1,24];amount:layers.tolerance;onEdit:n=>layers.tolerance=n}
     RowBar{
      Btn{text:layers.allColors?"全图匹配":"仅连续";onClicked:layers.allColors=!layers.allColors}
      Btn{text:layers.eight?"8 邻域":"4 邻域";onClicked:layers.eight=!layers.eight}
     }
    }
    Column{width:parent.width;visible:layers.freehand&&layers.mode!=="lasso"&&layers.mode!=="fix"
     Param{spec:["笔径 px",1,500,1,32];amount:layers.diameter;onEdit:n=>layers.diameter=n}
     Param{visible:!["brush","fix"].includes(layers.mode);spec:["硬度",0,100,1,85];amount:layers.hardness;onEdit:n=>layers.hardness=n}
     Param{visible:!["brush","fix"].includes(layers.mode);spec:["不透明度",1,100,1,100];amount:layers.strength;onEdit:n=>layers.strength=n}
     Btn{visible:layers.mode==="paint";text:"画笔颜色  "+layers.brushColor;onClicked:paintColor.open()}
     ColorDialog{id:paintColor;onAccepted:layers.brushColor=selectedColor.toString()}
    }
    Column{width:parent.width;visible:["remove","stamp","heal"].includes(layers.mode);spacing:4
     T{width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;color:w.accent;px:12;text:layers.commit?"修复中… Esc 取消":layers.mode==="remove"?"涂过小污点后松开。复杂纹理或大物体建议手动取样。":"Alt 单击干净位置，再涂抹目标。取样基于落笔前的画面。"}
     RowBar{spacing:4
      Btn{text:layers.local?"取当前层":"取可见合成";soft:true;onClicked:layers.local=!layers.local}
      Btn{visible:layers.mode!=="remove";text:layers.sampling?"请单击画布":"设取样点";onClicked:layers.sampling=true}
      Btn{visible:layers.mode==="remove";text:"高级参数";active:panel5.advanced;onClicked:panel5.advanced=!panel5.advanced}
     }
     Column{visible:panel5.advanced&&layers.mode==="remove";width:parent.width
      Param{spec:["修补半径",1,30,1,3];amount:layers.radius;onEdit:n=>layers.radius=n}
      Btn{text:layers.ns?"Navier–Stokes":"Telea";onClicked:layers.ns=!layers.ns}
     }
     T{text:layers.local?"固定补丁加在当前层上方":"固定补丁加在最上方，可隐藏或删除";dim:true;px:11}
    }
    Column{width:parent.width;visible:layers.mode==="local";spacing:6
     T{text:layers.draft?"预览 · "+["全层","选区","主体","背景"][layers.scope]+" / "+layers.focusLayer.name:"局部调整";bold:true;width:parent.width}
     RowBar{spacing:3
      Btn{text:"提亮主体";px:11;onClicked:layers.quick("bright",2)}
      Btn{text:"压暗背景";px:11;onClicked:layers.quick("dark",3)}
      Btn{text:"背景虚化";px:11;onClicked:layers.quick("blur",3)}
     }
     RowBar{spacing:3
      Repeater{model:["当前层","选区","主体","背景"]
       Btn{required property int index;required property string modelData;active:layers.scope===index;text:modelData;px:12;Layout.fillWidth:true;onClicked:{layers.scope=index;layers.localPreview()}}
      }
     }
     Grid{columns:3;spacing:3
      Repeater{model:[["bright","提亮"],["dark","压暗"],["blur","虚化"],["sharp","锐化"],["warm","调色"],["mosaic","马赛克"],["gray","灰度"],["invert","反色"],["mean","均值"],["median","中值"]]
       Btn{required property var modelData;width:(column.width-6)/3;height:28;text:modelData[1];px:12;active:layers.effect===modelData[0];onClicked:{layers.effect=modelData[0];layers.localPreview()}}
      }
     }
     Param{spec:["强度",0,100,1,75];amount:layers.amount;onEdit:n=>{layers.amount=n;layers.localPreview()}}
     Param{visible:layers.effect==="blur";spec:["半径 px",1,50,1,10];amount:layers.radiusLocal;onEdit:n=>{layers.radiusLocal=n;layers.localPreview()}}
     Column{visible:layers.effect==="warm";width:parent.width
      Param{spec:["色温",-100,100,1,35];amount:layers.warmth;onEdit:n=>{layers.warmth=n;layers.localPreview()}}
      Param{spec:["饱和度",-100,100,1,15];amount:layers.sat;onEdit:n=>{layers.sat=n;layers.localPreview()}}
      Param{spec:["对比度",-100,100,1,0];amount:layers.contrast;onEdit:n=>{layers.contrast=n;layers.localPreview()}}
     }
     RowBar{visible:w.height>=750
      Btn{text:"取消";onClicked:layers.cancelLayer()}
      Btn{visible:layers.mode==="local";text:"预览";onClicked:layers.localPreview()}
      Btn{text:"应用";filled:true;Layout.fillWidth:true;enabled:!!layers.draft&&!layers.painting&&!w.busy;onClicked:layers.applyDraft()}
     }
    }
    Column{width:parent.width;visible:layers.mode==="maskStroke";spacing:4
     RowBar{
      Btn{text:"保留";active:!layers.minus;Layout.fillWidth:true;onClicked:layers.minus=false}
      Btn{text:"去除";active:layers.minus;Layout.fillWidth:true;onClicked:layers.minus=true}
     }
     Btn{visible:!!layers.current.mask;text:layers.maskView?"查看合成":"查看当前蒙版";active:layers.maskView;onClicked:layers.maskView=!layers.maskView}
     Grid{columns:3;spacing:4
      Repeater{model:[["makeMask","选区建蒙版"],["load","载入选区"],["importMask","导入蒙版"],["disable",panel5.itemData.enabled===false?"恢复":"禁用"],["negative","反相"],["removeMask","移除"]]
       Btn{required property var modelData;width:(column.width-8)/3;px:11;text:modelData[1];soft:true;onClicked:if(modelData[0]==="importMask")layers.file("importMask");else layers.act(modelData[0])}
      }
     }
    }
    RowBar{spacing:4;visible:["rect","brush","lasso","fix","cut","wand"].includes(layers.mode)
     Btn{objectName:"splitLayer";text:"分离主体与背景";px:11;hint:"将主体移到独立层，保留带透明洞的背景";filled:true;Layout.fillWidth:true;enabled:layers.area>0;onClicked:{layers.act("split");layers.mode="move"}}
     Btn{text:"复制选区";enabled:layers.area>0;onClicked:layers.act("copy")}
     Btn{text:"取消";enabled:layers.area>=0;onClicked:layers.act("clear")}
    }
    Column{visible:!layers.placement&&layers.mode==="move";width:parent.width
     RowBar{visible:["import","newbg"].includes(panel5.itemData.role);Btn{text:"适应画布";onClicked:layers.act("fit")}Btn{text:"等比填充";onClicked:layers.act("fill")}}
     Param{id:opacityControl;spec:["不透明度",0,100,1,100];amount:panel5.alpha;onEdit:n=>{panel5.alpha=n;panel5.changeTransform()}}
    }
    Rule{}
    RowBar{height:35;spacing:6;visible:!layers.placement
     T{text:"换背景";bold:true}Flex{}
     Repeater{model:["#ffffff","#15171c","#afd8dd","#ebbb8c"]
      Rectangle{required property string modelData;width:23;height:23;radius:12;color:modelData;border.color:w.line
       MouseArea{anchors.fill:parent;onClicked:layers.act("solid",{color:parent.modelData})}
      }
     }
     Btn{sym:"palette";hint:"自选纯色";onClicked:colors.open()}
     Btn{sym:"image";hint:"换图片背景";onClicked:layers.file("background")}
    }
   }
   Column{width:parent.width;visible:panel5.tab==="stack"||panel5.tab==="edit"&&!layers.placement&&!layers.refining&&!layers.backdrop;spacing:5
    Rule{}
    RowBar{height:33;spacing:2
     T{text:"图层";bold:true}Flex{}
     Btn{sym:"plus";hint:"新建透明层";onClicked:layers.act("empty")}
     Btn{sym:"file-image";hint:"添加图片为图层";onClicked:layers.file("import")}
     Btn{sym:"copy";hint:"复制图层";onClicked:layers.act("duplicate")}
     Btn{sym:"trash-2";hint:"删除图层";enabled:layers.rows.length>2;onClicked:layers.act("delete")}
    }
    ListModel{id:layerList;dynamicRoles:true}
    Connections{target:layers;function onRowsChanged(){panel5.syncRows()}}
    Repeater{model:layerList
     Rectangle{
      id:row;required property int index;required property var slot; readonly property var modelData:slot;width:parent.width;height:44;radius:8
      color:layers.active===modelData.id?w.pick:hit.containsMouse?w.hover:w.field
      MouseArea{id:hit;anchors.fill:parent;hoverEnabled:true;property int start
       preventStealing:true
       onPressed:m=>start=m.y
       onPositionChanged:m=>{
        if(!pressed||row.modelData.pos===0||row.modelData.locked)return
        const y=mapToItem(body,m.x,m.y).y
        panel5.scrollBy=y<24?-8:y>body.height-24?8:0
        panel5.insertAt=Math.max(1,Math.min(layers.rows.length-1,row.modelData.pos-Math.round((m.y-start)/49)))
       }
       onCanceled:{panel5.insertAt=-1;panel5.scrollBy=0}
       ToolTip.visible:containsMouse&&!pressed;ToolTip.delay:500;ToolTip.text:row.modelData.name
       onReleased:m=>{
        panel5.insertAt=-1;panel5.scrollBy=0
        const to=row.modelData.pos-Math.round((m.y-start)/49)
        if(to!==row.modelData.pos&&(row.modelData.locked||to<1||to>=layers.rows.length)){w.say("不能跨过原图备份或移动锁定层");return}
        if(row.modelData.pos>0&&to!==row.modelData.pos&&layers.rows.length)layers.act("order",{to:to,target:row.modelData.id})
        else layers.pick(row.modelData.id)
       }
       onDoubleClicked:{layers.pick(row.modelData.id);panel5.tab="stack";titleBox.forceActiveFocus();titleBox.selectAll()}
      }
      Rectangle{height:2;width:parent.width;visible:panel5.insertAt===row.modelData.pos;color:w.accent}
      RowLayout{anchors.fill:parent;anchors.margins:3;spacing:2
       Btn{sym:row.modelData.shown?"eye":"eye-off";hint:"显示或隐藏";size:15;onClicked:layers.act("show",{target:row.modelData.id})}
       Image{source:w.frame(row.modelData.key);width:39;height:33;Layout.preferredWidth:33;Layout.preferredHeight:30;fillMode:Image.PreserveAspectFit;cache:false}
       Image{visible:!!row.modelData.mask;source:visible?w.frame(row.modelData.key+"m"):"";Layout.preferredWidth:28;Layout.preferredHeight:28;fillMode:Image.PreserveAspectFit;cache:false
        MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:layers.editMask(row.modelData.id)}
       }
       T{text:(row.modelData.owner?"随主体 · ":"")+row.modelData.name;Layout.fillWidth:true;Layout.minimumWidth:20;px:12;bold:row.modelData.id===layers.active}
       Btn{text:row.modelData.alpha+"%";px:11;hint:"调整不透明度";enabled:!row.modelData.locked;Layout.preferredWidth:42
        onClicked:if(!layers.readOnly&&!layers.draft){layers.pick(row.modelData.id);layers.enter("move");panel5.tab="edit";panel5.reset();body.contentY=0;opacityControl.focusNumber()}}
       Btn{text:row.modelData.locked?"已锁":"锁定";Layout.preferredWidth:36;hint:"切换锁定";px:11;active:row.modelData.locked===true;enabled:row.modelData.pos!==0;onClicked:layers.act("lock",{target:row.modelData.id})}
      }
     }
    }
    Column{width:parent.width;visible:panel5.tab==="stack";spacing:6
     T{visible:layers.current.role==="patch";width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;px:12;color:w.accent
      text:layers.current.owner?"跟随「"+(layers.rows.find(r=>r.id===layers.current.owner)?.name||"主体")+"」移动":"独立补丁，需单独移动"}
     TextField{id:titleBox;width:parent.width;height:34;color:w.ink;selectByMouse:true;maximumLength:80
      Binding on text{when:!titleBox.activeFocus;value:panel5.itemData.name;restoreMode:Binding.RestoreNone}
      background:Rectangle{color:w.field;radius:6;border.color:w.line}
      onAccepted:{layers.act("rename",{name:text});focus=false}
      Keys.onEscapePressed:focus=false
     }
     T{text:"回车重命名，拖动图层行排序。";dim:true;px:12}
     Btn{text:"移动、变换与不透明度";soft:true;width:parent.width;onClicked:{layers.enter("move");panel5.tab="edit";panel5.reset()}}
    }
   }
   Column{width:parent.width;visible:panel5.tab==="history"
    Repeater{model:panel5.visible&&panel5.tab==="history"?w.hist.length+1:0
     Btn{required property int index;text:index?index+"    "+(w.hist[index-1]?.title||w.hist[index-1]?.key):"打开图像";active:index===w.cursor;width:parent.width;onClicked:w.jump(index)}
    }
   }
  }
 }
 Rectangle{id:foot;anchors.bottom:parent.bottom;width:parent.width;height:54;color:w.panel
  Rule{}
  readonly property bool compactEdit:panel5.tab==="edit"&&(w.height<750&&layers.mode==="local"||layers.draft?.action==="transform"||!!layers.placement||layers.refining||layers.backdrop)
  RowLayout{anchors.fill:parent;anchors.margins:10;visible:foot.compactEdit
   Btn{text:"取消";enabled:!!layers.draft;onClicked:layers.cancelLayer()}
   Btn{visible:layers.mode==="local";text:"预览";onClicked:layers.localPreview()}
   Btn{text:"应用";filled:true;Layout.fillWidth:true;enabled:!!layers.draft&&!layers.painting&&!w.busy;onClicked:layers.applyDraft()}
  }
  RowLayout{anchors.fill:parent;anchors.margins:10;visible:!foot.compactEdit
   Btn{text:layers.current.role==="subject"?"导出透明主体":"导出当前层";hint:w.iw+" × "+w.ih+" · 保留透明度，"+(layers.current.role==="subject"?"含可见关联补丁，不含其他层":"仅当前层，不含关联补丁");soft:true;Layout.fillWidth:true;enabled:layers.rows.length>0&&!w.busy;onClicked:if(layers.draft)w.guardLayer(()=>w.dialog="exportLayer");else w.dialog="exportLayer"}
   Btn{text:"可见合成 PNG";enabled:!w.busy;filled:true;Layout.fillWidth:true;onClicked:w.exportCopy()}
  }
 }
 ColorDialog{id:colors;onAccepted:layers.act("solid",{color:selectedColor.toString()})}
}

