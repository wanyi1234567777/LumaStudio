import QtQuick
Timer{
 id:test
 property int step:-1
 property string job:captureMode.split(",")[2]||""
 repeat:true;interval:300
 function file(name){return backend.evidence(name)}
 function shot(name){w.notice="";if(!backend.shot(w,name))Qt.exit(52)}
 function drag(x,y,u,v){
  driver.send("photo","press",x,y);driver.send("photo","move",u,v);driver.send("photo","release",u,v)
 }
 function save(name){w.toSaveCSV=false;w.exporting=true;w.writeTo(file(name+".png"))}
 onTriggered:{
  if(w.busy||w.saving)return
  if(w.dialog||w.failure||w.notice.includes("失败")){console.error(w.failure,w.notice);Qt.exit(51);return}
  console.log(job,step,layers.area,layers.rows.length,w.cursor,w.notice)
  if(job==="5bench"){
   interval=35
   if(step===-1)w.add(file("../inputs/coffee.png"))
   if(step===0)layers.enter("cut")
   if(step===1){driver.phase("cut");drag(.106,.022,.827,.99)}
   if(step===2){driver.phase("correct");layers.minus=true;layers.diameter=8;drag(.145,.79,.232,.96)}
   if(step===3){driver.phase("");layers.act("keep",{feather:1})}
   if(step===4)layers.act("solid",{color:"#f3dfc0"})
   if(step===5){driver.phase("drag");layers.enter("move")}
   if(step>=6&&step<26)drag(.48,.41,step%2?.51:.45,.41)
   if(step===26){driver.phase("brush");layers.enter("brush");layers.combine=1;layers.diameter=23}
   if(step>=27&&step<47)drag(.3,.2+.02*(step-27),.7,.25+.02*(step-27))
   if(step===47){driver.phase("");layers.act("clear")}
   if(step===48){driver.phase("repair");layers.enter("remove");layers.diameter=12;drag(.187,.37,.188,.37)}
   if(step===49){driver.phase("reopen");driver.submitted(pipeline.nextSerial()+1);w.add(file("../5F/咖啡 示例.luma"))}
   if(step===50){driver.phase("");stop();Qt.quit()}
   step++;return
  }
  if(job.startsWith("5View")){
   if(step===-1){
    if(job==="5ViewLight")w.theme=1
    if(job==="5ViewFlat"){w.reduce=true;w.transparency=true}
    if(job==="5ViewNative")w.showMaximized()
    w.add(file("../5F/咖啡 示例.luma"))
   }
   if(step===0){layers.pick(layers.rows.find(r=>r.role==="subject").id);layers.enter("move")}
   if(step===1){shot("layers");layers.act("rename",{name:"主体层（咖啡杯、瓷碟与银勺） · 长名称检查 2026"})}
   if(step===2){layers.enter("local");layers.scope=2;layers.localPreview()}
   if(step===3){shot("local");layers.cancelLayer();layers.enter("remove")}
   if(step===4){shot("repair");w.compare=true}
   if(step===5){shot("compare");w.compare=false;layers.enter("move")}
   if(step===6){driver.send("photo","press",.48,.4);driver.send("photo","move",.5,.4)}
   if(step===7){shot("drag1");driver.send("photo","move",.53,.4)}
   if(step===8){shot("drag2");driver.send("photo","release",.55,.4)}
   if(step===9){shot("drag3");stop();Qt.quit()}
   step++;return
  }
  if(job==="5G"){
   if(lab.computing)return
   if(step===-1)w.add(file("../samples/objects.png"))
   if(step===0)w.route(2)
   if(step===1)analysis.measure()
   if(step===2){
    if(analysis.data5.total!==16){Qt.exit(70);return}
    backend.save(file("objects.csv"),analysis.data5.csv);shot("objects")
    analysis.exclude=true;analysis.measure()
   }
   if(step===3){
    if(analysis.data5.total!==12){Qt.exit(71);return}
    shot("excluded");w.add(file("../inputs/coffee.png"))
   }
   if(step===4)layers.enter("rect")
   if(step===5)layers.act("rect",{box:[120,65,160,135]})
   if(step===6){lab.region=true;w.route(1)}
   if(step===7){if(lab.rows.length!==9||lab.info.samples!==21600){console.log(lab.error);Qt.exit(72);return}
    shot("lab");w.saving=true;backend.exportLab(file("region.csv"))}
   if(step===8){stop();Qt.quit()}
   step++;return
  }
  if(job==="5F"){
   if(step===-1)w.add(file("../inputs/coffee.png"))
   if(step===0)layers.enter("cut")
   if(step===1)drag(.106,.022,.827,.99)
   if(step===2){layers.minus=false;layers.diameter=12;drag(.42,.87,.66,.85)}
   if(step===3){layers.minus=true;layers.diameter=8;drag(.145,.79,.232,.96)}
   if(step===4)layers.act("keep",{feather:1})
   if(step===5)layers.act("solid",{color:"#f3dfc0"})
   if(step===6){layers.enter("remove");layers.diameter=13;layers.hardness=100;layers.minus=false;drag(.187,.37,.188,.37)}
   if(step===7){layers.enter("local");layers.scope=2;layers.effect="bright";layers.amount=45;layers.localPreview()}
   if(step===8)layers.applyDraft()
   if(step===9){w.select("text");w.label="早安  Coffee";w.mark="#643d27";w.numbers=[15]}
   if(step===10){drag(.02,.075,.02,.075);w.apply()}
   if(step===11){layers.enter("move")}
   if(step===12){shot("annotated");save("redo")}
   if(step===13)w.jump(w.cursor-1)
   if(step===14){shot("before");save("saved")}
   if(step===15)w.writeProject(file("咖啡 示例.luma"))
   if(step===16){console.log("saved",JSON.stringify(layers.rows),w.dirty,w.hist.length);if(w.dirty||w.hist.length!==8)Qt.exit(58);else Qt.quit();stop()}
   step++;return
  }
  if(job==="5Freopen"){
   if(step===-1)w.add(file("咖啡 示例.luma"))
   if(step===0){console.log("restored",JSON.stringify(layers.rows),w.dirty,w.hist.length);if(w.cursor!==7||w.hist.length!==8||layers.rows.length!==5){Qt.exit(59);return}shot("reopened");save("reopened-image")}
   if(step===1)w.jump(8)
   if(step===2){shot("redo");save("redo-image")}
   if(step===3){layers.pick(layers.rows.find(v=>v.role==="subject").id);layers.act("move",{dx:32,dy:-3})}
   if(step===4){shot("moved");save("moved-image")}
   if(step===5){stop();Qt.quit()}
   step++;return
  }
  if(job==="5E"){
   if(step===-1)w.add(file("../inputs/coffee.png"))
   if(step===0)layers.enter("rect")
   if(step===1)layers.act("rect",{box:[170,80,190,145]})
   if(step===2){layers.enter("local");layers.scope=1;layers.effect="invert";layers.amount=60;layers.localPreview()}
   if(step===3){shot("preview");layers.applyDraft()}
   if(step===4){shot("applied");save("invert")}
   if(step===5)layers.act("clear")
   if(step===6){save("cleared")}
   if(step===7){stop();Qt.quit()}
   step++;return
  }
  if(job==="5D"){
   if(step===-1)w.add(file("../inputs/coffee.png"))
   if(step===0){layers.enter("remove");layers.diameter=13;layers.hardness=100;work.actual()}
   if(step===1){shot("before");drag(.187,.37,.188,.37)}
   if(step===2){shot("after");save("repaired")}
   if(step===3)layers.act("show")
   if(step===4){shot("hidden-window");save("hidden")}
   if(step===5)w.jump(0)
   if(step===6)save("undo")
   if(step===7)w.jump(1)
   if(step===8){shot("redo-window");save("redo")}
   if(step===9){stop();Qt.quit()}
   step++;return
  }
  if(job==="5C"||job==="5Chard"){
   const hard=job==="5Chard"
   if(step===-1)w.add(file(hard?"../inputs/chelsea.png":"../inputs/coffee.png"))
   if(step===0)layers.enter("cut")
   if(step===1){shot("original");if(hard)drag(.26,.25,.49,.54);else drag(.106,.022,.827,.99)}
   if(step===2){shot("automatic");backend.captureData("mask","first");layers.diameter=12;layers.minus=false;if(hard)drag(.35,.37,.403,.4);else drag(.42,.87,.66,.85)}
   if(step===3){layers.minus=true;layers.diameter=8;if(hard)drag(.32,.50,.44,.51);else drag(.145,.79,.232,.96)}
   if(step===4){shot("corrected");backend.captureData("mask","corrected-mask");layers.act("keep",{feather:1})}
   if(step===5){shot("transparent");layers.exportOne(file("subject.png"))}
   if(step===6)layers.act("solid",{color:"#f3dfc0"})
   if(step===7){shot("studio");save("merged")}
   if(step===8){work.actual();work.dx=0;work.dy=0;work.zoom(2)}
   if(step===9){shot("detail");if(layers.rows.length!==4)Qt.exit(57);else Qt.quit();stop()}
   step++;return
  }
  if(job==="5B"){
   if(step===-1)w.add(file("../inputs/coffee.png"))
   if(step===0)layers.enter("lasso")
   if(step===1)layers.act("lasso",{path:[85,210,120,90,280,92,380,200,260,310]})
   if(step===2){layers.mode="brush";layers.combine=1;drag(.2,.3,.6,.7)}
   if(step===3){shot("brush");layers.act("makeMask")}
   if(step===4){layers.mode="maskStroke";layers.minus=true;drag(.32,.1,.41,.88)}
   if(step===5){shot("mask");save("cut")}
   if(step===6){layers.mode="paint";drag(.2,.45,.8,.51)}
   if(step===7){shot("paint");layers.mode="erase";drag(.5,.1,.5,.8)}
   if(step===8){shot("erase");if(layers.rows.length!==3)Qt.exit(56);else Qt.quit();stop()}
   step++;return
  }
  if(step===-1)w.add(file("../inputs/coffee.png"))
  if(step===0)layers.enter("rect")
  if(step===1)drag(.23,.08,.69,.71)
  if(step===2){if(layers.area<=0){Qt.exit(54);return}shot("box");layers.act("split");layers.mode="move"}
  if(step===3){shot("aligned");save("restored")}
  if(step===4)drag(.46,.3,.60,.47)
  if(step===5){shot("moved");layers.exportOne(file("subject.png"))}
  if(step===6)layers.act("show")
  if(step===7){shot("hidden");w.jump(w.cursor-1)}
  if(step===8)layers.act("solid",{color:"#afd8dd"})
  if(step===9){shot("studio");save("merged")}
  if(step===10)layers.act("import",{file:file("subject.png").toString()})
  if(step===11){shot("import");if(layers.rows.length!==5)Qt.exit(55);else Qt.quit();stop()}
  step++
 }
}
