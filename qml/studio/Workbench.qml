import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tools.js" as D
import "Session.js" as Session
Item{
 id:editor
 property bool beforePatch:false
 Connections{target:backend;function onRepairCompare(active){editor.beforePatch=active}}
 property real factor:1
 property real dx:0
 property real dy:0
 property real divider:.5
 readonly property bool paired:w.compare&&w.parallel&&!w.hold
 readonly property real paneWidth:paired?viewport.width*.5:viewport.width
 readonly property real fitted:Math.min((paneWidth-24)/Math.max(1,w.result.pw||1),(viewport.height-24)/Math.max(1,w.result.ph||1))
 readonly property real mag:fitted*factor
 readonly property real ratio:mag*Screen.devicePixelRatio*(w.result.full?1:(w.meta.pw||1)/(w.meta.w||1))
 readonly property bool compactTools:width<970
 readonly property bool panelOpen:w.inspector
 readonly property bool tiny:width<900
 function screenPoint(x,y){
   if(!w.shape||!w.result.matrix)return Qt.point(0,0)
   const p=Session.mapPoint({x:x+.5,y:y+.5},w.shape.basis,w.result.matrix)
   return Qt.point(photo.x+p.x*mag,photo.y+p.y*mag)
 }
 function fit(){factor=1;dx=0;dy=0}
 function actual(){factor=factor/ratio;dx=0;dy=0;if(!w.result.full){w.full=true;w.update()}}
 function zoom(scale,x=0,y=0){
    const n=Math.max(.18,Math.min(factor*scale,24)),r=n/factor
    dx=x-(x-dx)*r;dy=y-(y-dy)*r;factor=n
 }
 function inspect(x,y){
   let u=((paired&&x<paneWidth?x+paneWidth:x)-photo.x)/photo.width,v=(y-photo.y)/photo.height
   if(!isFinite(u)||!isFinite(v)||u<0||u>=1||v<0||v>=1){w.sampleColor=[];return}
   let src=w.hold||w.compare&&x<(paired?paneWidth:viewport.width*divider)
   let px=Math.floor(u*w.result.pw),py=Math.floor(v*w.result.ph)
   if(src){const q=backend.sourcePoint(px,py);if(!q.length){w.sampleColor=[];return}px=q[0];py=q[1]}
   w.xx=px;w.yy=py;w.sampleColor=backend.pixel(src,px,py)
 }
 Rectangle{anchors.fill:parent;color:w.base}
 Rectangle{
  id:strip;height:46;width:parent.width;color:w.panel
  Rectangle{id:stripBg;anchors.fill:parent
   gradient:Gradient{GradientStop{position:0;color:w.dark?"#22262c":"#e4edf8"}GradientStop{position:1;color:w.dark?"#333a43":"#f7fbff"}}
  }
  Surface{id:stripTexture;substrate:stripBg}
  RowLayout{
   anchors.fill:parent;anchors.leftMargin:13;anchors.rightMargin:13;spacing:5
   Btn{sym:"panel-left-open";visible:!film.visible&&!editor.tiny;onClicked:w.thumbnails=true;hint:"展开缩略图"}
   Btn{surface:stripTexture;sym:"undo-2";enabled:w.cursor>0||!!layers.commit;onClicked:layers.undoLast();hint:"撤销  Ctrl+Z"}
   Btn{surface:stripTexture;sym:"redo-2";enabled:layers.undone.length>0||(!layers.commit&&w.cursor<w.hist.length);onClicked:layers.redoLast();hint:"重做  Ctrl+Y"}
   Rule{vert:true}
   Item{width:6}
   Item{
    id:island;Layout.preferredWidth:toolrow.width+10;Layout.preferredHeight:36
    Glass{anchors.fill:parent;scene:stripBg;tint:w.dark?.16:.52}
    Row{
     id:toolrow;anchors.centerIn:parent;spacing:editor.compactTools?0:4
     Repeater{model:D.tools
      Row{required property var modelData;required property int index;height:30
       Item{width:editor.compactTools?3:18;height:30;visible:(index===4||index===9)&&w.width>730;Rule{vert:true;anchors.centerIn:parent}}
       Btn{objectName:"tool"+index;surface:stripTexture;sym:modelData[0];size:editor.compactTools?16:18;hint:modelData[1];filled:index===w.tool;pill:true
        text:filled&&!editor.compactTools?modelData[1]:"";height:30;width:editor.compactTools?(w.width<730?28:32):filled?76:38
        onClicked:w.pickTool(index)}
      }
     }
    }
   }
   Flex{}
   Btn{surface:stripTexture;visible:w.width>=900;text:"智能抠图";active:w.op==="select"&&["cut","fix"].includes(layers.mode);onClicked:layers.enter("cut")}
   Btn{surface:stripTexture;visible:w.width>=980;text:"消除笔";active:w.op==="select"&&layers.mode==="remove";onClicked:layers.enter("remove")}
   Btn{surface:stripTexture;visible:w.width>=1180;text:"局部调整";active:w.op==="select"&&layers.mode==="local";onClicked:layers.enter("local")}
   Btn{surface:stripTexture;objectName:"layers";text:w.width>=800?"图层":"";sym:"images";active:w.op==="select";hint:"选区与图层";onClicked:layers.enter("rect")}
   Btn{surface:stripTexture;sym:"book-open";text:w.width>1030?"知识库":"";hint:"算法知识库";onClicked:w.help()}
   Rule{vert:true}
   Btn{surface:stripTexture;sym:"panel-right";hint:"显示或隐藏参数面板";onClicked:w.inspector=!w.inspector}
  }
  Rule{anchors.bottom:parent.bottom}
 }
 Rectangle{
  id:film;anchors.top:strip.bottom;anchors.bottom:footer.top
  width:w.thumbnails&&!editor.tiny?(w.width<1420?102:114):0
  visible:width>1;clip:true;color:w.dark?"#1c1e22":"#f2f6fa"
  Behavior on width{NumberAnimation{duration:w.reduce?0:200;easing.type:Easing.OutCubic}}
  Row{anchors.top:parent.top;anchors.topMargin:16;anchors.horizontalCenter:parent.horizontalCenter;spacing:9
   Icon{name:"images";ink:w.muted;side:16}
   T{text:"图像     "+w.docs.length;dim:true;px:12}
  }
  ListView{
   id:filmList;anchors.fill:parent;anchors.topMargin:47;anchors.bottomMargin:42;clip:true;spacing:9
   model:w.docs;currentIndex:w.current
   delegate:Item{
    required property var modelData;required property int index
    width:film.width;height:width*.59+23
    Rectangle{
     x:12;y:4;width:parent.width-24;height:width/1.5+6;radius:7
     color:hit.containsMouse?w.hover:"transparent";border.width:2;border.color:w.current===index?"#269aff":"transparent"
     T{visible:thumbnail.status!==Image.Ready;anchors.centerIn:parent;text:thumbnail.status===Image.Error?"点击重试":"载入中";dim:true;px:11}
     Image{id:thumbnail;anchors.fill:parent;anchors.margins:4;source:modelData.project?(w.rev&&w.docs[index]?.version?"image://studio/thumb"+w.docs[index].version+"/0":""):modelData.url;sourceSize.width:240;fillMode:Image.PreserveAspectCrop;clip:true;asynchronous:true}
    }
    T{anchors.bottom:parent.bottom;width:parent.width-12;x:6;text:modelData.title.replace(/\.[^.]+$/,"");color:index===w.current?w.accent:w.muted;px:11;horizontalAlignment:Text.AlignHCenter}
    HoverHandler{id:filmHover;blocking:false}
    MouseArea{id:hit;anchors.fill:parent;hoverEnabled:true;onClicked:{
     if(thumbnail.status===Image.Error){
      thumbnail.source=""
      thumbnail.source=Qt.binding(()=>modelData.project&&w.docs[index]?.version?"image://studio/thumb"+w.docs[index].version+"/0":modelData.url)
     }
     w.openDoc(index)
    }}
    Btn{visible:w.current===index&&filmHover.hovered;anchors.right:parent.right;width:24;height:24;soft:true;sym:"x";size:13;hint:"关闭文档  Ctrl+W";onClicked:w.closeCurrent(false)}
   }
   footer:Item{width:film.width;height:52;Btn{anchors.centerIn:parent;sym:"plus";text:"添加";px:12;onClicked:w.openFiles()}}
  }
  Btn{anchors.bottom:parent.bottom;anchors.bottomMargin:6;anchors.horizontalCenter:parent.horizontalCenter;sym:"panel-left-close";hint:"收起缩略图";onClicked:w.thumbnails=false}
 }
 Item{
  id:viewport;anchors.top:strip.bottom;anchors.left:film.right;anchors.right:right.left;anchors.bottom:footer.top;clip:true
  Item{
   id:plane;anchors.fill:parent
   Rectangle{anchors.fill:parent;color:w.base}
   Image{visible:w.meta.channels===4||layers.rows.length>0;x:photo.x;y:photo.y;width:photo.width;height:photo.height;fillMode:Image.Tile;source:"qrc:/qml/studio/check.svg"}
   Rectangle{
    visible:photo.proof&&[4,5].includes(layers.proofMode);color:layers.proofMode===4?"black":"white"
    x:photo.x;y:photo.y;width:photo.width;height:photo.height
   }
   Image{
    id:photo;objectName:"photo";visible:!planes.visible
    readonly property bool proof:layers.refining&&layers.report.inspect!==undefined&&!w.hold&&!w.compare
    source:w.frame(w.hold?"aligned":proof&&layers.before?"proofBefore":proof&&layers.report.inspect!==6?"proof":editor.beforePatch?"comparison":"result");cache:false
    width:Math.max(0,(w.result.pw||1)*editor.mag);height:Math.max(0,(w.result.ph||1)*editor.mag)
    x:(editor.paired?editor.paneWidth:0)+(editor.paneWidth-width)/2+editor.dx;y:(viewport.height-height)/2+editor.dy
    smooth:true
   }
   Item{
    id:planes;visible:layers.moving&&!w.hold&&(!w.compare||editor.paired);clip:true
    x:photo.x;y:photo.y;width:photo.width;height:photo.height
    Repeater{
     model:planes.visible?layers.rows.length:0
     Image{
      id:planeImage;required property int index
      readonly property var row:layers.rows[layers.rows.length-1-index]||({})
      readonly property var m:(follows?layers.planeMap(row):row.matrix)||[1,0,0,1,0,0]
      readonly property bool follows:row.id===layers.active||row.owner===layers.active&&!row.locked
      visible:!!row.draw
      source:visible?w.frame(row.key+"p"):"";cache:false
      width:(row.width||1)*editor.mag;height:(row.height||1)*editor.mag
      x:(m[4]+(follows&&!layers.placement?layers.mx:0))*editor.mag
      y:(m[5]+(follows&&!layers.placement?layers.my:0))*editor.mag
      transform:Matrix4x4{matrix:Qt.matrix4x4(planeImage.m[0],planeImage.m[2],0,0,planeImage.m[1],planeImage.m[3],0,0,0,0,1,0,0,0,0,1)}
     }
    }
   }
   Item{
    visible:w.compare&&!w.hold;clip:true;width:editor.paired?editor.paneWidth:viewport.width*editor.divider;height:parent.height
    Rectangle{anchors.fill:parent;color:w.base}
    Image{x:photo.x-(editor.paired?editor.paneWidth:0);y:photo.y;width:photo.width;height:photo.height;cache:false;source:visible?w.frame("aligned"):"";smooth:true}
   }
  }
  MouseArea{
   id:canvas;objectName:"canvas";anchors.fill:parent;hoverEnabled:true;acceptedButtons:Qt.LeftButton|Qt.RightButton|Qt.MiddleButton
   property real startX;property real startY;property real oldX;property real oldY
   property bool moving:false
   property var initial:null
   property var anchor
   property bool adjust:false
   function pointAt(m){
     const p={x:(m.x-photo.x)/editor.mag,y:(m.y-photo.y)/editor.mag}
     const o=initial
     const u=Session.mapPoint(p,w.result.matrix,o.basis)
     return {x:Math.max(0,Math.min(o.width-1,Math.floor(u.x))),y:Math.max(0,Math.min(o.height-1,Math.floor(u.y)))}
   }
   function drag(m){
     if(!initial||!w.marking)return
     const p=pointAt(m),o=initial
     let n=Object.assign({},o)
     if(adjust){n.ex=p.x;n.ey=p.y}
     else{
        let dx=Math.max(-Math.min(o.x,o.ex),Math.min(o.width-1-Math.max(o.x,o.ex),p.x-anchor.x))
        let dy=Math.max(-Math.min(o.y,o.ey),Math.min(o.height-1-Math.max(o.y,o.ey),p.y-anchor.y))
        n.x+=dx;n.y+=dy;n.ex+=dx;n.ey+=dy
     }
     w.setShape(n)
   }
   onReleased:m=>{if(initial){drag(m);initial=null;w.update()}}
   onCanceled:{initial=null;if(w.marking)w.cancelDraft()}
   cursorShape:w.space||w.op==="move"?pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor:Qt.CrossCursor
   onWheel:ev=>editor.zoom(Math.pow(1.15,ev.angleDelta.y/120),(ev.x%editor.paneWidth)-editor.paneWidth/2,ev.y-height/2)
   onDoubleClicked:editor.fit()
   onExited:w.sampleColor=[]
   onPressed:m=>{
    workspace.forceActiveFocus()
    if(m.button===Qt.RightButton){context.popup();return}
    moving=w.space||m.button===Qt.MiddleButton||!["draw","text","grow","select","pick"].includes(w.op)
    startX=m.x;startY=m.y;oldX=editor.dx;oldY=editor.dy
    if(!moving&&["draw","text","grow"].includes(w.op)){
     if(m.x<photo.x||m.y<photo.y||m.x>=photo.x+photo.width||m.y>=photo.y+photo.height||w.hold||w.compare&&m.x<(editor.paired?editor.paneWidth:viewport.width*editor.divider))return
     if(w.marking){
       if(!w.result.full||!w.result.matrix){w.say("正在载入全尺寸画布");return}
       initial=w.shape
       if(!initial){
          const x=Math.floor((m.x-photo.x)/editor.mag),y=Math.floor((m.y-photo.y)/editor.mag)
          initial={id:w.cursor+1,basis:w.result.matrix,width:w.result.pw,height:w.result.ph,x:x,y:y,ex:x,ey:y}
          adjust=w.op==="draw"
       }else{
          const end=editor.screenPoint(initial.ex,initial.ey)
          adjust=w.op==="draw"&&Math.hypot(m.x-end.x,m.y-end.y)<12
       }
       anchor=pointAt(m);drag(m);return
     }
     w.sx=Math.max(0,Math.min(1,(m.x-photo.x)/photo.width));w.sy=Math.max(0,Math.min(1,(m.y-photo.y)/photo.height));w.edited=true;w.pending=true;w.update()
    }
    if(w.op==="pick")editor.inspect(m.x,m.y)
    if(w.op==="pick"&&w.sampleColor.length){
     copyBox.text="#"+w.sampleColor.map(v=>v.toString(16).padStart(2,'0')).join("").toUpperCase()
     copyBox.selectAll();copyBox.copy();w.say("已复制色值 "+copyBox.text)
    }
   }
   onPositionChanged:m=>{
     if(pressed&&initial)drag(m)
     if(pressed&&moving){editor.dx=oldX+m.x-startX;editor.dy=oldY+m.y-startY}
     editor.inspect(m.x,m.y)
   }
  }
  Rectangle{visible:w.op==="grow"&&w.sx>=0&&w.pending&&!w.hold
   x:photo.x+photo.width*w.sx-6;y:photo.y+photo.height*w.sy-6
   width:12;height:12;radius:6;color:"transparent";border.color:"#ff6a2b";border.width:2}
  Repeater{model:w.marking&&w.shape&&!w.hold?(w.op==="text"?1:2):0
    Rectangle{required property int index
     property point pos:w.shape?editor.screenPoint(index?w.shape.ex:w.shape.x,index?w.shape.ey:w.shape.y):Qt.point(0,0)
     x:pos.x-5;y:pos.y-5;width:10;height:10;radius:5;color:index?"#258aff":"#191d27";border.color:"white"
    }
  }
  CropOverlay{photoItem:photo;visible:w.op==="crop"&&w.pending&&!w.compare&&!w.hold&&w.result.full&&!w.space;anchors.fill:parent}
  TextEdit{id:copyBox;visible:false}
  LayerCanvas{anchors.fill:parent;photoItem:photo;visible:w.op==="select"&&!w.hold;enabled:visible&&!w.space}
  Rectangle{visible:false
   x:Math.min(canvas.mouseX,canvas.startX);y:Math.min(canvas.mouseY,canvas.startY)
   width:Math.abs(canvas.mouseX-canvas.startX);height:Math.abs(canvas.mouseY-canvas.startY);color:"#22006aff";border.color:"white"
   T{color:"white";text:Math.round(parent.width/editor.mag)+" × "+Math.round(parent.height/editor.mag)}
  }
  Menu{id:context
   MenuItem{text:"适应窗口";onTriggered:editor.fit()}
   MenuItem{text:"原图对比";onTriggered:w.compare=!w.compare}
   MenuItem{text:editor.paired?"拖动分割   F7":"并排对比   F7";onTriggered:{w.parallel=!w.parallel;w.compare=true}}
   MenuItem{text:"显示 / 隐藏面板";onTriggered:w.hidePanels()}
  }
  Repeater{model:w.compare||w.hold?2:0
   Rectangle{required property int index;visible:!index||!w.hold
    x:index?viewport.width-width-26:26;y:26;width:76;height:30;color:"#b0121922";radius:15
    T{text:index?"处理结果":w.result.mapped?"对齐原图":"原图";color:"white";anchors.centerIn:parent;px:12}
   }
  }
  Rectangle{visible:editor.paired;anchors.centerIn:parent;width:1;height:parent.height;color:w.track}
  Item{
   id:split;visible:w.compare&&!w.hold&&!editor.paired;x:parent.width*editor.divider-width/2;width:42;height:parent.height
   Rectangle{height:parent.height;width:2;anchors.centerIn:parent;color:"white"}
   Surface{id:photoTexture;substrate:plane;area:Qt.rect(split.x-4,split.height/2-25,50,50)}
   Loader{active:w.legacy;anchors.centerIn:parent;sourceComponent:Glass{width:40;height:40;scene:plane;tint:.65}}
   Lens{visible:!w.legacy;anchors.centerIn:parent;width:40;height:40;surface:photoTexture;kind:2
    pressure:grab.pressed&&!w.reduce?1:0;warmth:grab.containsMouse?1:0}
   Icon{anchors.centerIn:parent;name:"chevrons-left-right";side:22;ink:"white"}
   MouseArea{id:grab;objectName:"divider";anchors.fill:parent;cursorShape:Qt.SplitHCursor;hoverEnabled:true
    property real offset
    onPressed:m=>offset=m.x-width/2
    onPositionChanged:m=>{if(pressed)editor.divider=Math.max(.03,Math.min(.97,(split.x+m.x-offset)/viewport.width))}
    onDoubleClicked:editor.divider=.5
   }
  }
 }
 Item{
  Inspector{anchors.fill:parent;visible:w.op!=="select"}
  LayerPanel{anchors.fill:parent;visible:w.op==="select"}
  id:right;anchors.right:parent.right;anchors.top:strip.bottom;anchors.bottom:footer.top
  width:w.inspector?(w.width<1050?278:w.width<1420?294:310):0
  visible:width>0;clip:true
  Behavior on width{NumberAnimation{duration:w.reduce?0:210;easing.type:Easing.OutCubic}}
 }
 Rectangle{
  id:footer;anchors.bottom:parent.bottom;width:parent.width;height:34;color:w.panel
  RowLayout{
   anchors.fill:parent;anchors.leftMargin:15;anchors.rightMargin:15;spacing:w.narrow?5:11
   Icon{name:"image";side:15;ink:w.muted}
   T{visible:w.width>=1030||!layers.commit;px:11;color:w.dirty||w.edited||layers.draft||layers.commit?w.accent:w.muted
    text:w.dirty||w.edited||layers.draft||layers.commit?(w.hasProject?"工程未保存":"有修改"):w.hasProject?"工程已保存":"无修改"}
   T{text:(w.result.pw||0)+" × "+(w.result.ph||0);dim:true;px:11}
   Rule{vert:true}
   T{text:w.meta.ext||w.filename.split(".").pop().toUpperCase();px:11;dim:true}
   Btn{text:w.result.full?"全尺寸":"代理 · 复核";px:11;hint:"切换全尺寸复核，像素操作自动使用全尺寸";active:w.full;onClicked:{w.full=!w.full;w.update()}}
   Flex{}
   Icon{name:"crosshair";side:15;ink:w.muted;visible:!editor.tiny}
   T{text:w.sampleColor.length?"X  "+w.xx+"    Y  "+w.yy:"X  —    Y  —";px:11;dim:true;visible:!editor.tiny}
   Rectangle{width:12;height:12;radius:3;visible:!editor.tiny;color:w.sampleColor.length?Qt.rgba(w.sampleColor[0]/255,w.sampleColor[1]/255,w.sampleColor[2]/255,1):w.track}
   T{text:w.sampleColor.length?"R  "+w.sampleColor[0]+"    G  "+w.sampleColor[1]+"    B  "+w.sampleColor[2]:"R  —    G  —    B  —";px:11;dim:true;visible:!editor.tiny}
   Flex{}
   Btn{sym:"minus";size:15;hint:"缩小";onClicked:editor.zoom(1/1.2)}
   T{text:(editor.ratio*100).toFixed(1)+"%";px:12;bold:true}
   Btn{sym:"plus";size:15;hint:"放大";onClicked:editor.zoom(1.2)}
   Rule{vert:true}
   Btn{sym:"maximize";size:15;hint:"适应窗口  Ctrl+0";onClicked:editor.fit()}
   Btn{text:"1:1";px:12;hint:"原图像素比例  Ctrl+1";onClicked:editor.actual()}
   Rule{vert:true}
   Icon{name:"timer";side:15;ink:w.muted}
   T{text:w.writingProject?"正在保存工程…":layers.commit?layers.stateLabel+(layers.pendingCount>1?" · "+layers.pendingCount+" 项":""):w.busy?"正在预览…":"预览  "+(w.result.ms||0).toFixed(1)+" ms";px:11;dim:!layers.commit}
   Btn{visible:!!layers.commit;hint:"取消未完成的操作  Esc";text:"取消";onClicked:layers.cancelLayer()}
  }
 }
}
