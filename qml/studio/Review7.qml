import QtQuick
import "Placement.js" as Place
Timer {
 id:run
 property string job:captureMode.split(",")[2]||""
 repeat:true;interval:275
 property int step:0
 property string initial:""
 property string after:""
 property var point:[]
 property var command
 function check(ok,msg){if(!ok){console.error("FAIL",job,step,msg);stop();Qt.exit(97);throw Error(msg)}}
 function file(name){return backend.evidence(name)}
 function shot(name){w.notice="";check(backend.shot(w,name),"shot")}
 function send(kind,x,y){driver.send("photo",kind,x/w.iw,y/w.ih)}
 function handle(i){return Place.frame(layers.draft,layers.bounds,work.mag)[i]}
 function subject(){layers.pick(layers.rows.find(r=>r.role==="subject").id)}
 function exportImage(name){
  w.toSaveCSV=false;w.exporting=true;w.writeTo(file(name+".png"))
 }
 function drag(x,y,u,v){send("press",x,y);send("move",u,v);send("release",u,v)}
 function fine(){
  switch(step++){
   case 0:w.docs=[];w.add(file("../inputs/coffee.png"));break
   case 1:layers.enter("cut");break
   case 2:drag(63.6,8.8,496.2,396);break
   case 3:layers.diameter=12;layers.minus=false;drag(252,348,396,340);break
   case 4:layers.diameter=8;layers.minus=true;drag(87,316,139.2,384);break
   case 5:shot("cut");backend.captureData("mask","hard");layers.startRefine();break
   case 6:check(layers.refining,"refine");work.actual();work.zoom(4);work.dx=215*work.mag;work.dy=-33*work.mag
    backend.captureData("proof","before");initial=backend.checksum("result");break
   case 7:shot("black-before");layers.viewProof(5);break
   case 8:shot("white-before");layers.propose({smooth:1,guide:65});break
   case 9:layers.diameter=10;layers.minus=true;layers.brushMode=1;drag(71.5,229.5,74.5,252.5);break
   case 10:check(layers.draft.strokes.length===1,"ink");after=backend.checksum("result");layers.undoLast();break
   case 11:check(layers.draft.strokes.length===0,"undo ink");layers.redoLast();break
   case 12:check(after===backend.checksum("result"),"redo ink")
    shot("white-after");layers.viewProof(4);break
   case 13:shot("black-after");work.fit();break
   case 14:layers.diameter=22;drag(75.5,361.5,85.5,359.5);drag(454.5,366.5,469.5,365.5)
    layers.brushMode=0;layers.minus=false;layers.diameter=4
    drag(452.5,150.5,464.5,173.5)
    console.log("ink",JSON.stringify(layers.draft.strokes));break
   case 15:shot("fine");backend.captureData("proof","after");after=backend.checksum("result");layers.applyDraft();break
   case 16:check(after===backend.checksum("result")&&w.cursor===4,"exact refine");layers.background(file("../inputs/桌布 背景.png"));break
   case 17:layers.fitBackground=true;layers.propose({fitImage:true});break
   case 18:shot("fit");layers.fitBackground=false;layers.propose({fitImage:false});break
   case 19:shot("fill");layers.applyDraft();break
   case 20:backend.captureData("result","background");layers.enter("remove");layers.diameter=13;layers.hardness=100;drag(112.2,148,112.8,148);break
   case 21:shot("repair");backend.captureData("result","patched");check(!!layers.current.owner,"repair linkage");subject();layers.enter("move");layers.startPlace()
    layers.propose({scale:88,angle:-6,dx:43,dy:-8});break
   case 22:shot("place");layers.applyDraft();break
   case 23:shot("composition-window");layers.exportOne(file("subject.png"));break
   case 24:check(w.dirty,"export dirty");exportImage("composition");break
   case 25:layers.act("move",{dx:8,dy:2});break
   case 26:layers.undoLast();break
   case 27:check(w.cursor===7&&w.hist.length===8,"cursor");subject();w.writeProject(file("咖啡 修边.luma"));break
   case 28:check(!w.dirty,"project write");console.log("PASS",backend.checksum("result"));stop();Qt.quit()
  }
 }
 property int cycle:0
 property double start:0
 property string expected:""
 property string placed:""
 function reopen(){
  switch(step++){
   case 0:w.docs=[];w.add(file("咖啡 修边.luma"));break
   case 1:check(layers.current.role==="subject"&&w.cursor===7&&w.hist.length===8,"relocation")
    shot("open");initial=backend.checksum("result");exportImage("reopened");break
   case 2:layers.redoLast();break
   case 3:check(w.cursor===8&&initial!==backend.checksum("result"),"redo")
    exportImage("redo");break
   case 4:layers.undoLast();break
   case 5:check(initial===backend.checksum("result"),"undo");layers.startRefine();break
   case 6:layers.propose({guide:76,smooth:1});layers.viewProof(2);break
   case 7:shot("local-mask");layers.viewProof(6);break
   case 8:shot("new-preview");w.dismiss();break
   case 9:check(initial===backend.checksum("result")&&w.cursor===7,"refine cancel")
    layers.startRefine();break
   case 10:layers.viewProof(6);layers.propose({smooth:1,guide:45})
    layers.diameter=4;layers.minus=true;layers.brushMode=1;drag(149,164,146,174);break
   case 11:after=backend.checksum("result");check(after!==initial,"mask unchanged");layers.applyDraft();break
   case 12:check(w.cursor===8&&w.hist.length===8&&after===backend.checksum("result"),"branch")
    shot("edited");exportImage("edited-image");break
   case 13:layers.undoLast();break
   case 14:check(initial===backend.checksum("result"),"mask undo");layers.redoLast();break
   case 15:check(after===backend.checksum("result"),"mask redo")
    w.writeProject(file("继续 编辑.luma"));break
   case 16:layers.act("solid",{color:"#434f68"});break
   case 17:shot("second-background");exportImage("second");break
   case 18:check(w.dirty,"dirty");console.log("PASS",initial,after);stop();Qt.quit()
  }
 }
 function soak(){
  interval=60
  if(!start){start=driver.now();w.docs=[]}
  switch(step++){
   case 0:w.add(file("咖啡 修边.luma"));break
   case 1:check(layers.current.role==="subject"&&w.cursor===7,"start")
    if(!initial)initial=backend.checksum("result")
    check(initial===backend.checksum("result"),"reopen pixels")
    layers.startRefine();break
   case 2:layers.propose({guide:65,smooth:1});layers.minus=true;layers.diameter=4
    drag(149,164,146,174);break
   case 3:if(!expected)expected=backend.checksum("result")
    check(expected===backend.checksum("result")&&expected!==initial,"matte preview")
    layers.applyDraft();break
   case 4:check(expected===backend.checksum("result"),"matte commit")
    layers.enter("move");layers.startPlace();layers.propose({dx:17,dy:-5,scale:82.5,angle:9.5});break
   case 5:if(!placed)placed=backend.checksum("result")
    check(placed===backend.checksum("result")&&placed!==expected,"place preview");layers.applyDraft();break
   case 6:check(placed===backend.checksum("result")&&w.cursor===9,"place commit")
    driver.memory(cycle,9,"placed");layers.undoLast();break
   case 7:check(expected===backend.checksum("result"),"undo");layers.redoLast();break
   case 8:check(placed===backend.checksum("result"),"redo");exportImage("check");break
   case 9:check(!w.failure&&w.dirty,"write");w.removeCurrent();break
   case 10:check(w.current===-1&&pipeline.cacheBytes()===0,"release");driver.memory(++cycle,0,"closed");step=0
    if(driver.now()-start>=(job==="7stress"?900000:12000)){
     console.log("PASS duration",driver.now()-start,"cycles",cycle,initial,expected,placed);stop();Qt.quit()}
  }
 }
 property bool playing:false
 property int variant:0
 property Connections events:Connections{
  target:driver
  enabled:run.running&&run.job==="7bench"
  function onInputEvent(kind,index,x,y,mode){
   if(kind==="done"){run.playing=false;return}
   const k=kind+"-"+index
   if(kind==="param"){layers.propose({guide:index%101});return}
   if(kind==="cutStart"){
    run.drag(63.6,8.8,496.2,396);driver.version(k);return
   }
   if(kind==="abort"){w.dismiss();driver.version(k);return}
   if(kind==="pen"){
    layers.minus=index%2===0;run.drag(x,y,x+3,y+6);return
   }
   const action=kind.split("_")[1]
   run.send(action,x,y)
   if(action==="press")run.check(!!layers.grab&&layers.grab.kind===mode,"grip "+k)
   if(action==="move"){run.check(layers.moving,"fast plane");driver.version(k)}
  }
 }
 function replay(plan,delay){
  playing=true;plan.push([delay,"done",0,0,0,0]);driver.play(plan)
 }
 function motion(i){
  const type=["scale","turn","pan"][i%3],h=[2,4,-1][i%3],d=layers.draft
  const cx=d.cx+d.dx,cy=d.cy+d.dy,p=h<0?[cx,cy]:handle(h)
  let plan=[[0,type+"_press",i,p[0],p[1],h]],x,y
  for(let j=1;j<=36;j++){
   let f=j/36
   if(h===2){x=p[0]-48*Math.sin(Math.PI*.8*f);y=p[1]-42*Math.sin(Math.PI*.8*f)}
   if(h===4){
    const angle=2*Math.PI*1.08*f,a=p[0]-cx,b=p[1]-cy
    x=cx+a*Math.cos(angle)-b*Math.sin(angle);y=cy+a*Math.sin(angle)+b*Math.cos(angle)
   }
   if(h<0){x=p[0]+24*f;y=p[1]-14*f}
   plan.push([20*j,type+"_move",i*36+j,x,y,h])
  }
  plan.push([740,type+"_release",i,x,y,h])
  replay(plan,900)
 }
 function bench(){
  interval=35
  if(step===0){w.docs=[];w.add(file("咖啡 修边.luma"));step++;return}
  if(step===1){driver.phase("geometry");work.factor=.65;layers.enter("move");step++;return}
  if(step>=2&&step<26){
   let n=step++-2
   if(n%2===0){layers.startPlace();motion(n/2)}
   else{check(!!layers.draft&&!layers.grab,"settled");layers.cancelLayer()}
   return
  }
  switch(step++){
   case 26:driver.phase("refine");work.fit();layers.startRefine();break
   case 27:{
    let p=[]
    for(let i=0;i<120;i++)p.push([i*20,"param",i,0,0,0])
    replay(p,2490);break
   }
   case 28:{
    check(layers.draft.guide===18,"last guide")
    layers.diameter=6
    let p=[]
    for(let i=0;i<20;i++)p.push([i*50,"pen",i,144+i,164+i,0])
    replay(p,1060);break
   }
   case 29:check(layers.draft.strokes.length===20,"20 ordered");layers.undoLast();break
   case 30:check(layers.draft.strokes.length===19,"undo tail");layers.cancelLayer();break
   case 31:driver.phase("cancel");w.add(file("../inputs/coffee.png"));break
   case 32:layers.enter("cut");break
   case 33:replay([[0,"cutStart",0,0,0,0],[180,"abort",0,0,0,0]],300);break
   case 34:driver.phase("");check(w.cursor===0&&!layers.commit,"cancel");console.log("PASS last",w.rev,backend.checksum("result"));stop();Qt.quit()
  }
 }
 function view(){
  switch(step++){
   case 0:w.docs=[];if(job==="7flat"){w.reduce=true;w.transparency=true}
    if(job==="7view")w.showMaximized()
    if(job==="7light")w.theme=1
    w.add(file("咖啡 修边.luma"));break
   case 1:layers.enter("move");layers.autoPick=true;work.actual();work.factor*=.25;work.dx=12;work.dy=-10
    layers.startPlace();break
   case 2:shot("quarter");layers.cancelLayer();work.actual();break
   case 3:layers.pick("base");send("press",312,166);send("release",312,166)
    check(layers.current.role==="subject","pick rotated");layers.startPlace();break
   case 4:shot("actual");layers.cancelLayer();break
   case 5:w.parallel=true;w.compare=true;work.actual();layers.startPlace();break
   case 6:shot("paired");layers.cancelLayer();w.compare=false;work.fit();break
   case 7:layers.startRefine();break
   case 8:work.actual();work.zoom(4);work.dx=148*work.mag;layers.viewProof(5);break
   case 9:send("press",152,200);send("move",154,204);break
   case 10:shot("tip");send("release",154,204);break
   case 11:check(layers.draft.strokes.length===1,"tip");layers.viewProof(1);break
   case 12:shot("overlay");layers.cancelLayer();work.fit();break
   case 13:w.add(file("../inputs/rocket.jpg"));break
   case 14:console.log("JPEG sRGB",w.meta.converted);layers.enter("cut");break
   case 15:drag(278,106,370,409);break
   case 16:shot("rocket");layers.startRefine();break
   case 17:layers.propose({guide:75,feather:1});break
   case 18:backend.captureData("proof","rocket-alpha");shot("rocket-edge");stop();Qt.quit()
  }
 }
 function geometry(){
  switch(step++){
   case 0:w.docs=[];w.add(file("../5F/咖啡 示例.luma"));break
   case 1:initial=backend.checksum("result");subject();layers.enter("move");work.factor=.78;layers.startPlace();break
   case 2:point=handle(2);send("press",...point);check(layers.grab?.kind===2,"corner");break
   case 3:shot("1-down");send("move",point[0]-44,point[1]-40);break
   case 4:shot("2-drag");send("move",point[0]-80,point[1]-74);send("release",point[0]-80,point[1]-74);break
   case 5:shot("3-up");console.log("scale",JSON.stringify(layers.draft),JSON.stringify(layers.bounds),JSON.stringify(handle(0)))
    point=handle(4);send("press",...point);check(layers.grab?.kind===4,"rotation")
    send("move",point[0]+38,point[1]+4);send("release",point[0]+38,point[1]+4);break
   case 6:shot("4-rotate");command=layers.draft;after=backend.checksum("result");layers.applyDraft();break
   case 7:shot("5-apply");check(after===backend.checksum("result")&&w.cursor===8,"draft/commit")
    const patch=layers.rows.find(r=>r.owner===layers.active)
    const a=Place.map(command,106,141)
    console.log("patch",JSON.stringify(patch.matrix),JSON.stringify(a),JSON.stringify(command))
    check(Math.hypot(a[0]-patch.matrix[4],a[1]-patch.matrix[5])<.00001,"patch");layers.undoLast();break
   case 8:check(w.cursor===7&&initial===backend.checksum("result"),"undo");shot("6-undo");layers.redoLast();break
   case 9:check(w.cursor===8&&after===backend.checksum("result"),"redo");layers.startPlace();layers.setPlace("dx",32);break
   case 10:w.dismiss();break
   case 11:check(w.cursor===8&&after===backend.checksum("result"),"cancel");console.log("PASS",initial,after);stop();Qt.quit()
  }
 }
 onTriggered:{
  if(w.busy||w.saving||playing)return
  check(!w.dialog&&!w.failure,w.failure||w.dialog)
  if(job==="7bench"){bench();return}
  if(["7view","7light","7flat","7software","7dpi"].includes(job)){view();return}
  if(job==="7open"){reopen();return}
  if(job==="7stress"||job==="7smoke"){soak();return}
  if(job==="7B"){fine();return}
  geometry()
 }
}
