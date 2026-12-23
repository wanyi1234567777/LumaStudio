import QtQuick
Item {
 id:surface
 required property Item photoItem
 readonly property real unit:photoItem.width/Math.max(1,w.iw)
 Rectangle{
  id:maskFrame;visible:!layers.refining&&!!layers.current.mask&&layers.maskView&&!w.compare
  clip:true;color:"black";x:surface.photoItem.x;y:surface.photoItem.y;width:surface.photoItem.width;height:surface.photoItem.height
  Image{
   id:maskPixels;source:visible?w.frame(layers.current.key+"raw"):"";cache:false
   readonly property var m:layers.current.matrix||[1,0,0,1,0,0]
   width:(layers.current.width||1)*surface.unit;height:(layers.current.height||1)*surface.unit
   x:m[4]*surface.unit;y:m[5]*surface.unit
   transform:Matrix4x4{matrix:Qt.matrix4x4(maskPixels.m[0],maskPixels.m[2],0,0,maskPixels.m[1],maskPixels.m[3],0,0,0,0,1,0,0,0,0,1)}
  }
 }
 Image{visible:!layers.refining&&!maskFrame.visible&&!w.compare&&layers.mode!=="local"&&layers.area>=0&&layers.displayMode<3;x:surface.photoItem.x;y:surface.photoItem.y;width:surface.photoItem.width;height:surface.photoItem.height;source:visible?w.frame(["selection","mask","edge"][layers.displayMode]):"";cache:false}
 Rectangle{
  visible:layers.painting&&["rect","cut"].includes(layers.mode)
  x:input.translateBox?marquee.x+input.mouseX-input.ax:Math.min(input.ax,input.mouseX);y:input.translateBox?marquee.y+input.mouseY-input.ay:Math.min(input.ay,input.mouseY)
  width:input.translateBox?marquee.width:Math.abs(input.mouseX-input.ax);height:input.translateBox?marquee.height:Math.abs(input.mouseY-input.ay);border.color:"white";color:"#331085ff"
 }
 Rectangle{
  id:marquee;property var box:layers.rectangle||[0,0,0,0]
  visible:!!layers.rectangle&&!layers.painting&&!w.compare
  x:surface.photoItem.x+box[0]*surface.unit;y:surface.photoItem.y+box[1]*surface.unit
  width:box[2]*surface.unit;height:box[3]*surface.unit;color:"transparent";border.color:"white"
  Repeater{model:4
   Rectangle{required property int index;width:10;height:10;radius:2;color:"white";border.color:"#116dd6"
    x:(index%2?marquee.width:0)-5;y:(index>=2?marquee.height:0)-5}
  }
 }
 Rectangle{
  visible:layers.sourceX>=0&&["stamp","heal"].includes(layers.mode)
  x:surface.photoItem.x+(layers.sourceX+.5)*surface.unit-7;y:surface.photoItem.y+(layers.sourceY+.5)*surface.unit-7
  width:14;height:14;radius:7;border.width:2;border.color:"white";color:"#cd1689ff"
 }
 Canvas{
  id:feedback;opacity:.65
  // Only the temporary ink texture is bounded. Commands retain full image coordinates.
  readonly property real density:Math.min(1,1400/Math.max(1,w.iw,w.ih))
  x:surface.photoItem.x;y:surface.photoItem.y
  width:Math.ceil(w.iw*density);height:Math.ceil(w.ih*density)
  transformOrigin:Item.TopLeft;scale:surface.unit/density
  visible:layers.freehand&&(layers.painting||!!layers.commit?.path)
  property int drawn:0
  property bool rebuild:true
  function invalidate(){rebuild=true;if(visible)requestPaint()}
  onVisibleChanged:invalidate()
  onWidthChanged:invalidate()
  onHeightChanged:invalidate()
  Connections{target:layers
   function onCommitChanged(){feedback.invalidate()}
   function onQueueChanged(){feedback.invalidate()}
  }
  onDensityChanged:invalidate()
  function stroke(ctx,c,p,start){
   if(!c||!p||!p.length||start>=p.length)return
   ctx.beginPath();ctx.strokeStyle=c.minus||c.combine===2?"#ff6155":"#30b7ff"
   ctx.lineCap="round";ctx.lineJoin="round";ctx.lineWidth=c.action==="lasso"?2:Math.max(1,c.diameter*density)
   const first=Math.max(0,start-2)
   for(let i=first;i<p.length;i+=2){
    const x=(p[i]+.5)*density,y=(p[i+1]+.5)*density
    if(i===first){ctx.moveTo(x,y);ctx.lineTo(x+.01,y)}else ctx.lineTo(x,y)
   }
   ctx.stroke()
  }
  onPaint:{
   const ctx=getContext("2d")
   if(rebuild){
    ctx.reset();drawn=0;rebuild=false
    ctx.beginPath();ctx.rect(0,0,w.iw*density,w.ih*density);ctx.clip()
    if(layers.commit?.path)stroke(ctx,layers.commit,layers.commit.path,0)
    for(const c of layers.queue)stroke(ctx,c,c.path,0)
   }
   if(layers.painting){stroke(ctx,input.captured,input.points,drawn);drawn=input.points.length}
  }
 }
 Rectangle{
  visible:input.containsMouse&&layers.freehand&&layers.mode!=="lasso"
  width:layers.diameter*surface.unit;height:width;radius:width/2;color:"transparent";border.color:"white"
  x:input.mouseX-width/2;y:input.mouseY-height/2
  Rectangle{anchors.fill:parent;anchors.margins:-1;radius:width/2;color:"transparent";border.color:"#99000000"}
 }
 Handles{photo:surface.photoItem}
 MouseArea{
  property var points:[]
  property var captured:null
  id:input;anchors.fill:parent;acceptedButtons:Qt.LeftButton;hoverEnabled:true
  onWheel:ev=>ev.accepted=layers.painting
  cursorShape:layers.mode==="move"?Qt.SizeAllCursor:Qt.CrossCursor
  property real ax;property real ay
  property bool translateBox:false
  property var baseBox
  function shift(x,y){return [Math.max(0,Math.min(w.iw-baseBox[2],baseBox[0]+x-startX)),Math.max(0,Math.min(w.ih-baseBox[3],baseBox[1]+y-startY)),baseBox[2],baseBox[3]]}
  property int startX;property int startY
  function xAt(x){return Math.round((x-surface.photoItem.x)/surface.unit)}
  function yAt(y){return Math.round((y-surface.photoItem.y)/surface.unit)}
  Connections{target:layers;function onCancelSerialChanged(){layers.painting=false}}
  property string dot:""
  onDoubleClicked:{
   if(layers.placement||layers.refining)return
   layers.cancelGesture()
   const latest=layers.queue.length?layers.queue[layers.queue.length-1]:layers.commit||w.hist[w.cursor-1]
   if(dot&&latest?.uid===dot){layers.undoLast();layers.undone=[]}
   dot="";editor.fit()
  }
  onCanceled:if(layers.painting)layers.cancelGesture()
  onPressed:m=>{
   if(w.compare&&(!editor.paired||m.x<editor.paneWidth)){m.accepted=false;return}
   const cx=(m.x-surface.photoItem.x)/surface.unit,cy=(m.y-surface.photoItem.y)/surface.unit
   if(layers.placement){layers.startHandle(cx,cy,surface.unit);return}
   if(layers.mode==="local"||!w.result.full||!surface.photoItem.contains(mapToItem(surface.photoItem,m.x,m.y))){m.accepted=false;return}
   if(!layers.canBegin())return
   if(layers.mode==="move"){
    if(layers.autoPick){
     const id=pipeline.hit(cx,cy)
     if(!id){w.say("这里没有可编辑像素");return}
     layers.pick(id)
    }
    if(!layers.movable())return
   }
   captured=layers.freehand?layers.beginStroke():null
   if(layers.mode==="move"&&(layers.current.locked||!layers.current.shown)){w.say("请先显示并解锁当前层");return}
   driver.log("down",0,captured?.uid||layers.active)
   workspace.forceActiveFocus();ax=m.x;ay=m.y;startX=xAt(ax);startY=yAt(ay);layers.painting=true
   translateBox=false;baseBox=layers.rectangle
   if(baseBox&&!layers.combine){
    const u=m.x-marquee.x,v=m.y-marquee.y,left=Math.abs(u)<10,top=Math.abs(v)<10
    if((left||Math.abs(u-marquee.width)<10)&&(top||Math.abs(v-marquee.height)<10)){
     startX=baseBox[0]+(left?baseBox[2]:0);startY=baseBox[1]+(top?baseBox[3]:0)
     ax=surface.photoItem.x+startX*surface.unit;ay=surface.photoItem.y+startY*surface.unit
    }else translateBox=u>=0&&v>=0&&u<marquee.width&&v<marquee.height
   }
   points=[Math.floor((ax-surface.photoItem.x)/surface.unit),Math.floor((ay-surface.photoItem.y)/surface.unit)];feedback.drawn=0;feedback.requestPaint()
   if(["stamp","heal"].includes(layers.mode)){
    if(layers.sampling||m.modifiers&Qt.AltModifier){layers.sourceX=points[0];layers.sourceY=points[1];layers.sampling=false;layers.painting=false;return}
    if(layers.sourceX<0){w.say("先按 Alt 单击干净区域取样");layers.painting=false}
   }
  }
  function placeAt(m,done){
   layers.handle((m.x-surface.photoItem.x)/surface.unit,(m.y-surface.photoItem.y)/surface.unit,m.modifiers,surface.unit,done)
  }
  onPositionChanged:m=>{
   if(layers.grab){placeAt(m,false);return}
   if(!layers.painting)editor.inspect(m.x,m.y)
   if(layers.painting&&layers.freehand){points.push(layers.refining?Math.floor((m.x-surface.photoItem.x)/surface.unit):xAt(m.x),layers.refining?Math.floor((m.y-surface.photoItem.y)/surface.unit):yAt(m.y));feedback.requestPaint()}
   if(layers.painting&&layers.mode==="move")layers.slide(xAt(m.x)-startX,yAt(m.y)-startY)
  }
  onReleased:m=>{
   if(layers.grab){placeAt(m,true);return}
   if(!layers.painting)return
   layers.painting=false;driver.log("release",0,captured?.uid||layers.active)
   const x=xAt(m.x),y=yAt(m.y)
   if(translateBox){layers.act("rect",{box:shift(x,y)});return}
   if(layers.mode==="wand"){layers.act("wand",{x:points[0],y:points[1],tolerance:layers.tolerance,eight:layers.eight,all:layers.allColors,combine:layers.combine});return}
   if(layers.freehand){
    if(m.x!==ax||m.y!==ay)points.push(layers.refining?Math.floor((m.x-surface.photoItem.x)/surface.unit):x,layers.refining?Math.floor((m.y-surface.photoItem.y)/surface.unit):y)
    if(layers.refining){captured.path=points.slice();layers.addInk(captured);feedback.invalidate();return}
    dot=points.length===2&&ax===m.x&&ay===m.y?captured.uid:""
    captured.path=points.slice();layers.accept(captured);feedback.invalidate();return
   }
   if(layers.mode==="move"){
    if(x===startX&&y===startY){layers.cancelGesture();return}
    layers.slide(x-startX,y-startY);layers.act("move",{dx:x-startX,dy:y-startY});return
   }
   const u=Math.max(0,Math.min(w.iw,x)),v=Math.max(0,Math.min(w.ih,y))
   if(u!==startX&&v!==startY)layers.act(layers.mode==="cut"?"cut":"rect",{iterations:layers.iterations,grow:layers.grow,smooth:layers.smooth,combine:layers.combine,box:[Math.min(startX,u),Math.min(startY,v),Math.abs(u-startX),Math.abs(v-startY)]})
  }
 }
}
