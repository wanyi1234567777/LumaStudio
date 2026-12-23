import QtQuick
Timer {
 id:run
 property string job:captureMode.split(",")[2]||""
 repeat:true;interval:90
 property int step:0
 property int cycle:0
 property double started:0
 property string original:""
 property string altered:""
 function check(ok,reason){
  if(!ok){console.error("FAIL",job,cycle,step,w.cursor,reason);stop();Qt.exit(93);throw new Error(reason)}
 }
 function mouse(k,x,y){driver.send("photo",k,x,y)}
 function drag(x,y,u,v){mouse("press",x,y);mouse("move",u,v);mouse("release",u,v)}
 function coffee(){w.add(backend.evidence("../inputs/coffee.png"))}
 function demo(){w.add(backend.evidence("../5F/咖啡 示例.luma"))}
 function stress(){
  if(!started){started=driver.now();w.docs=[]}
  switch(step++){
   case 0:coffee();break
   case 1:original=backend.checksum("result");layers.enter("rect");break
   case 2:drag(.25,.25,.7,.7);break
   case 3:check(layers.area===48600,"selection");layers.act("split");break
   case 4:check(original===backend.checksum("result"),"split");drag(.4,.4,.45,.42);break
   case 5:altered=backend.checksum("result");check(original!==altered,"move");w.jump(2);break
   case 6:check(original===backend.checksum("result"),"undo");w.jump(3);break
   case 7:check(altered===backend.checksum("result"),"redo");layers.enter("brush");layers.combine=1;drag(.2,.2,.4,.4);break
   case 8:check(layers.area>0&&w.cursor===4,"brush");driver.memory(cycle,w.cursor,"photo");demo();break
   case 9:check(w.cursor===7&&layers.rows.length===5,"project");w.jump(8);break
   case 10:check(layers.rows.length===6,"redo text");driver.memory(cycle,w.cursor,"project");w.removeCurrent();break
   case 11:check(w.cursor===4&&layers.area>0&&altered===backend.checksum("result"),"restore");w.removeCurrent();break
   case 12:driver.memory(++cycle,w.cursor,"closed");step=0
    if(driver.now()-started>=(job==="6stress"?900000:60000)){console.log("PASS duration",driver.now()-started,"cycles",cycle);stop();Qt.quit()}
  }
 }
 property bool playing:false
 property int sequence:0
 property int before:0
 property int repairIndex:0
 property double repairTime:0
 property string restoreHash:""
 property string fixedHash:""
 property var ctrl:null
 property Connections events:Connections{
  enabled:run.running
  target:driver
  function onInputEvent(kind,index,x,y,mode){
   if(kind==="done"){run.playing=false;return}
   if(kind==="press"&&mode>=0)layers.combine=mode
   mouse(kind,x,y)
   if(kind==="move"&&mode<0){
    check(layers.moving,"missing plane")
    driver.version("move-"+index)
   }
   if(kind==="press"&&mode>=0){
    check(layers.painting,"not accepted")
    driver.version("stroke-"+index)
   }
  }
 }
 function play(plan,end){
  playing=true
  plan.push([end,"done",0,0,0,0])
  driver.play(plan)
 }
 function movePlan(){
  const plan=[[0,"press",0,.48,.41,-1]]
  for(let i=1;i<=150;i++){
   const x=i<=80?.48+i*.002:.64-(i-80)*.0015
   plan.push([20*i,"move",i,x,.41+.03*Math.sin(i*Math.PI/50),-1])
  }
  plan.push([3020,"release",151,.535,.41,-1])
  play(plan,3100)
 }
 function paintPlan(){
  const plan=[]
  for(let i=0;i<20;i++){
   let y=.24+i*.021
   let pts=i%4===0?[[.36,y]]:i%4===1?[[.28,y],[.42,y+.06],[.58,y-.05],[.7,y]]:
      i%4===2?[[.62,y],[.39,y-.08],[.68,y+.02]]:[[.27,y],[-.035,y+.03],[.43,y-.015],[.32,y]]
   const combine=i%5===4?2:1
   plan.push([i*50,"press",i,...pts[0],combine])
   for(let j=1;j<pts.length;j++)plan.push([i*50+j*7,"move",i,...pts[j],combine])
   plan.push([i*50+28,"release",i,...pts[pts.length-1],combine])
  }
  play(plan,1040)
 }
 function shot(name){check(backend.shot(w,name),"shot")}
 function workflow(){
  if(step===5){
   if(interval<400){interval=450;return}
   interval=200
   check(w.dialog==="writeError"&&w.dirty,"unsaved failure");shot("failure");w.dismiss()
  }else if(step===8){
   w.notice=""
   check(w.dialog==="layerDraft","protected draft");shot("draft");w.dismiss()
  }else check(!w.dialog,w.failure)
  switch(step++){
   case 0:w.docs=[];demo();break
   case 1:check(layers.rows.length===5&&w.cursor===7&&w.hist.length===8,"old file")
    layers.pick(layers.rows.find(r=>r.role==="subject").id);layers.enter("move");break
   case 2:shot("workspace");work.zoom(1.13);work.dx=15;work.dy=-6
    layers.act("move",{dx:32,dy:-3});break
   case 3:original=backend.checksum("result");layers.enter("brush");layers.diameter=21;layers.combine=1
    drag(.2,.34,.61,.51);break
   case 4:check(layers.area>0,"selection");altered=backend.checksum("mask")
    w.writeProject(backend.evidence("absent/测试.luma"));break
   case 5:w.writeProject(backend.evidence("复验 另存.luma"))
    layers.act("rename",{name:"保存时继续编辑"});break
   case 6:check(w.dirty&&w.cursor===10,"newer edits");layers.enter("local");layers.quick("bright",2);break
   case 7:w.openDoc(0);break
   case 8:check(!!layers.draft,"draft lost");layers.cancelLayer();coffee();break
   case 9:check(w.current===1,"switch");w.openDoc(0);break
   case 10:check(backend.checksum("result")===original&&backend.checksum("mask")===altered&&
       work.dx===15&&work.dy===-6&&layers.current.role==="subject"&&layers.diameter===21,"restore")
    w.closeCurrent(true);check(w.dialog==="quit","quit guard");w.dismiss();check(!w.exiting,"abort exit")
    layers.editMask(layers.active);break
   case 11:check(layers.maskView&&backend.checksum("mask")===altered,"view mask")
    shot("mask");layers.enter("brush");mouse("press",.25,.2);mouse("move",.39,.35);break
   case 12:shot("stroke1");mouse("move",.55,.35);break
   case 13:shot("stroke2");mouse("release",.67,.44);break
   case 14:shot("stroke3");w.openDoc(1);break
   case 15:layers.enter("cut");break
   case 16:drag(.106,.022,.827,.99);check(!!layers.commit,"cut started")
    driver.log("cancelInput");w.dismiss();check(!layers.commit,"cancel");driver.log("cancelled")
    layers.enter("rect");break
   case 17:check(w.cursor===0,"late result");layers.act("rect",{box:[60,42,120,90]});break
   case 18:check(layers.area===10800,"rect area");layers.act("keep",{feather:1});break
   case 19:layers.act("solid",{color:"#21af74"});break
   case 20:layers.enter("remove");layers.diameter=10;drag(.17,.21,.18,.21);break
   case 21:layers.enter("local");layers.quick("bright",2);break
   case 22:layers.applyDraft();break
   case 23:check(w.dirty&&w.cursor===5,"local applied");w.writeProject(backend.evidence("离线 样片.luma"));break
   case 24:check(!w.dirty,"project saved");w.exporting=true;w.writeTo(backend.evidence("导出.png"));break
   case 25:shot("saved");console.log("PASS failure, draft, newer edits, switch, mask, strokes, cancel, save");stop();Qt.quit()
  }
 }
 function large(){
  switch(step++){
   case 0:w.docs=[];w.add(backend.evidence("../inputs/large.jpg"));break
   case 1:check(w.meta.w===4000&&w.meta.h===3000,"12 MP");driver.memory(0,0,"proxy");layers.enter("rect");break
   case 2:check(w.result.full,"full");driver.memory(0,0,"full");layers.act("rect",{box:[200,300,1400,1700]});break
   case 3:layers.act("keep");break
   case 4:layers.act("solid",{color:"#336699"});break
   case 5:driver.memory(0,w.cursor,"four");layers.act("duplicate");break
   case 6:if(layers.rows.length<8){step--;layers.act("duplicate");return}
    driver.memory(0,w.cursor,"eight");layers.act("move",{dx:4,dy:3});break
   case 7:check(layers.current.matrix[4]===4,"large move")
    driver.memory(0,w.cursor,"moved");w.jump(w.cursor-1);break
   case 8:check(layers.current.matrix[4]===0,"large undo");coffee();break
   case 9:driver.memory(0,w.cursor,"twoDocuments");w.removeCurrent();break
   case 10:check(layers.rows.length===8,"large restored");w.removeCurrent();break
   case 11:driver.memory(0,w.cursor,"closed");check(pipeline.cacheBytes()===0,"cache release")
    console.log("PASS 12 MP proxy/full, 4/8 layers, undo, restore and close");stop();Qt.quit()
  }
 }
 function history(){
  const depth=[0,10,20,45,60][cycle]
  switch(step++){
   case 0:coffee();break
   case 1:layers.enter("rect");break
   case 2:layers.act("rect",{box:[25,20,430,360]});break
   case 3:layers.act("keep",{feather:1});break
   case 4:layers.act("solid",{color:"#f3dfc0"});break
   case 5:original=backend.checksum("result");ctrl=w.hist.slice();layers.enter("remove");layers.diameter=12;break
   case 6:{
    let items=ctrl.slice()
    for(let i=0;i<depth;i++)items.push(layers.command("rename",{name:"主体"}))
    w.hist=items;w.cursor=items.length;w.update();break
   }
   case 7:check(original===backend.checksum("result")&&layers.rows.length===4,"constant input")
    driver.log("depth",depth);drag(.187,.37,.188,.37);break
   case 8:if(!cycle)altered=backend.checksum("result")
    check(backend.checksum("result")===altered&&w.cursor===depth+4,"repair equivalence")
    if(++cycle===5){console.log("PASS fixed stack 0/10/20/45/60 extra steps");stop();Qt.quit()}
    else {step=6;layers.pick(layers.rows.find(r=>r.role==="subject").id)}
  }
 }
 function continuous(){
  if(playing)return
  switch(step++){
   case 0:coffee();break
   case 1:layers.enter("rect");break
   case 2:drag(.11,.09,.79,.88);break
   case 3:layers.act("keep",{feather:1});break
   case 4:layers.act("solid",{color:"#f3dfc0"});break
   case 5:check(layers.rows.length===4,"4 layers");work.zoom(1.037);original=backend.checksum("result")
    layers.enter("move");driver.phase("held");movePlan();break
   case 6:check(w.cursor===4&&w.hist[3].dx===33&&w.hist[3].dy===0&&layers.current.matrix[4]===33&&!layers.moving,"translation")
    driver.phase("");w.jump(3);break
   case 7:check(backend.checksum("result")===original,"drag undo");layers.enter("brush")
    layers.diameter=16;layers.hardness=100;driver.phase("ink");paintPlan();break
   case 8:driver.phase("");check(w.cursor===23,"twenty strokes")
    check(backend.captureData("mask","actual"),"mask")
    check(backend.save(backend.evidence("paths.csv"),"combine,path\n"+w.hist.slice(3).map(c=>c.combine+","+c.path.join(" ")).join("\n")),"paths")
    altered=backend.checksum("mask");layers.undoLast();break
   case 9:check(w.cursor===22,"undo one");layers.redoLast();break
   case 10:check(w.cursor===23&&backend.checksum("mask")===altered,"redo one")
    drag(.6,.6,.4,.45);drag(.23,.2,.6,.35);layers.undoLast();break
   case 11:check(w.cursor===24,"undo pending")
    mouse("press",.3,.2);mouse("move",.7,.4);w.dismiss();mouse("release",.7,.4)
    check(!layers.commit&&w.cursor===24,"gesture escape")
    w.jump(23);break
   case 12:check(backend.checksum("mask")===altered,"undo after branch")
    layers.act("clear");break
   case 13:layers.enter("move");drag(.48,.41,.51,.41);break
   case 14:if(w.cursor<45){step--;drag(.48,.41,w.cursor%2?.51:.45,.41);break}
    check(w.cursor===45,"history");restoreHash=backend.checksum("result")
    layers.enter("remove");layers.diameter=12;layers.hardness=85;break
   case 15:check(restoreHash===backend.checksum("result"),"same start")
    driver.log("repairStart",repairIndex);drag(.187,.37,.188,.37);break
   case 16:check(w.cursor===46&&layers.rows.length===5,"repair")
    if(!repairIndex)fixedHash=backend.checksum("result")
    check(fixedHash===backend.checksum("result")&&fixedHash!==restoreHash,"repair equality")
    repairIndex++;w.jump(45);if(repairIndex<5)step=15;break
   case 17:check(restoreHash===backend.checksum("result"),"restore");w.jump(46);break
   case 18:check(fixedHash===backend.checksum("result"),"redo repair");layers.act("show",{target:layers.rows.find(r=>r.role==="patch").id});break
   case 19:check(restoreHash===backend.checksum("result"),"hidden")
    console.log("PASS 33 0 / 20 strokes / cancel / 5 repairs",fixedHash);stop();Qt.quit()
  }
 }
 onTriggered:{
  if(w.busy||w.saving||playing)return
  if(job==="6workflow"){workflow();return}
  check(!w.dialog&&!w.failure,w.notice+w.failure)
  if(job==="6large"){large();return}
  if(job==="6depth"){history();return}
  if(job==="6stress"||job==="6smoke")stress()
  if(job==="6input")continuous()
 }
}
