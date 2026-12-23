import QtQuick
Timer{
 property bool enabled:false
 property int step:-1
 property string job:enabled?captureMode.split(",")[2]:""
 property string folder:job==="light"?"light/":"dark/"
 property var names:["01-welcome","02-studio","03-filter","04-compare","05-lab","05-results","06-analysis","07-library","08-settings","09-export"]
 property var keys:["transform","crop","gray","equal","gauss","median","sharp","morph","canny","hough","otsu","grow","draw","text","hough"]
 property var modals:["keys","about","error","clear","quit"]
 running:enabled;interval:job==="all"||job==="light"?530:420;repeat:true
 function verify(){
   let failures=0
   function expect(result,name){if(!result){console.error("FAIL",name);failures++}else console.log("PASS",name)}
   expect(lab.rows.length===9&&lab.rows.every(r=>r.mse>0&&Math.abs(10*Math.log10(65025/r.mse)-r.psnr)<1.e-6),"experiment")
   w.route(0);w.openDoc(0);expect(w.meta.w===3600&&w.result.pw===1800,"open")
   const orig=backend.pixel(true,200,200).join(",")
   w.select("gray");w.apply();let gray=backend.pixel(false,200,200)
   expect(w.dirty&&gray[0]===gray[1]&&gray[1]===gray[2],"commit")
   w.jump(0);expect(backend.pixel(false,200,200).join(",")===orig,"undo")
   w.jump(1);expect(backend.pixel(false,200,200).join(",")===gray.join(","),"redo")
   w.openDoc(1);w.openDoc(0);expect(w.cursor===1&&w.dirty,"document restore")
   w.select("canny");w.change(0,200);expect(w.invalid,"validation")
   w.select("tone");w.change(0,.5);w.update()
   expect(w.result.bins[0].reduce((s,n)=>s+n,0)===w.result.pw*w.result.ph,"histogram")
   work.zoom(1.5);expect(work.factor===1.5,"zoom");work.fit()
   w.theme=1;expect(!w.dark,"light")
   w.route(2);expect(w.result.metrics.length===6,"analysis")
   w.route(3);w.route(0);expect(w.page===0,"navigation")
   expect(w.unsaved(),"unsaved")
   w.openDoc(0);w.jump(0);w.select("gauss");w.change(0,9);w.apply()
   expect(w.hist.length===1&&w.hist[0].key==="gauss"&&w.cursor===1,"branch")
   work.zoom(1.3);work.dx=19;w.openDoc(1);w.openDoc(0)
   expect(work.dx===19&&Math.abs(work.factor-1.3)<.001,"viewport")
   w.change(0,11);w.pickTool(2);expect(w.dialog==="draft"&&w.op==="gauss","draft guard")
   w.dismiss();w.closeCurrent(false);expect(w.dialog==="quit","dirty close")
   w.dismiss();expect(w.current===0&&w.dirty,"cancel close")
   w.removeCurrent();expect(w.docs.length===4&&w.current===0&&!w.dirty,"close one")
   if(Application.arguments.includes("--check")&&w.contentItem.GraphicsInfo.api===GraphicsInfo.Software)
     expect(w.flat,"software fallback")
   Qt.exit(failures?3:0)
 }
 function save(name){if(!backend.shot(w,name)){console.error("Capture failed");Qt.exit(2)}}
 function event(id,kind="move",u=.5,v=.5){driver.send(id,kind,u,v)}
 function motion(){
    if(step===-1){w.openDoc(0);interval=350;step++;return}
    interval=48
    if(step===0)save("idle")
    if(step===1)event("folder-open","move",.14)
    if(step===4){save("open");event("folder-open","move",.87)}
    if(step===6)save("openRight")
    if(step===7)event("apply","move",.12)
    if(step===10){save("left");event("apply","move",.8)}
    if(step===12){save("right");event("apply","press",.8)}
    if(step===14){save("pressed");event("apply","move",-1)}
    if(step===15)event("apply","release",-1)
    if(step===18){
        if(!w.pending){console.error("cancel failed");Qt.exit(3);return}
        save("release");workspace.forceActiveFocus();event("apply","focus")
    }
    if(step===20){save("focus");event("apply","key",Qt.Key_Space)}
    if(step===23){save("disabled");w.jump(0);w.select("tone",true);w.notice=""}
    if(step===24)w.route(2)
    if(step>=25&&step<=30)save("switch"+step)
    if(step===25)w.page=1
    if(step===26)w.route(0)
    if(step===31){w.compare=true;w.change(0,.75)}
    if(step===34){save("split");event("divider","press",.18);event("divider","move",.21)}
    if(step===35){
        if(Math.abs(work.divider-.5)>.005){console.error("divider jumped");Qt.exit(3);return}
        event("divider","release",.21);w.compare=false;w.dialog="material";interval=230
    }
    if(step===36){save("lines"); materialLab.offset=5}
    if(step===37){save("shift"); w.bend=0}
    if(step===38){save("zero"); w.bend=2.4;materialLab.material=2}
    if(step===39){save("snow");materialLab.material=3}
    if(step===40){save("lake");w.dialog="";w.theme=1;w.select("tone",true);interval=300}
    if(step===41){save("day");stop();Qt.quit()}
    step++
 }
 property real sliderPeak:0
 property int group:-1
 property double started:0
 function bench(){
    if(step<0){
        w.legacy=job==="oldbench";w.transparency=job==="flatbench";w.openDoc(0)
        step=0;interval=900;return
    }
    const now=Date.now()
    if(now-started>=3200){
        group++;step=0;started=now;interval=16
        driver.phase(group<5?job+"-"+["static","hover","tools","slider","zoom"][group]:"")
        if(group>=5){stop();Qt.quit();return}
    }
    const t=(now-started)/1000
    if(group===1)event("folder-open","move",.5+.73*Math.sin(9*t))
    if(group===2&&step%5===0)w.select(step%10?"move":"pick")
    if(group===3){
        if(!step)w.select("tone")
        if(step===4)event("slider-曝光","press",.5)
        if(step>4)event("slider-曝光","move",.5+.35*Math.sin(t*3))
        sliderPeak=Math.max(Math.abs(w.numbers[0]),sliderPeak)
    }
    if(group===4&&!step){event("slider-曝光","release",.5);console.log("slider peak",sliderPeak);if(sliderPeak<1){stop();Qt.exit(31);return}}
    if(group===4){work.factor=1.25+.15*Math.sin(t*4);work.dx=60*Math.cos(t*3)}
    step++
 }
 function flow(){
    interval=110
    if(w.busy||w.saving)return
    if(w.dialog){console.error("dialog",w.dialog,w.failure);Qt.exit(16);return}
    const path=testRoot.toString()
    if(!path.startsWith("file:")){Qt.exit(15);return}
    if(step===-1)w.openDoc(0)
    if(step===0){w.select("gauss");w.change(0,9);w.apply()}
    if(step===1){w.select("gray");w.apply()}
    if(step===2){
        if(w.cursor!==2||!w.dirty){Qt.exit(17);return}
        w.exporting=true;w.writeTo(path+"copy.png")
    }
    if(step===3){
        if(!w.dirty||w.saved!==0){Qt.exit(18);return}
        w.exporting=false;w.writeTo(path+"saved.png")
    }
    if(step===4){
        if(w.dirty||w.saved!==2){Qt.exit(19);return}
        w.jump(1);w.writeTo(path+"missing/fail.png")
    }
    if(step===5){
        if(!w.dirty||w.saved!==2){Qt.exit(20);return}
        w.jump(2);w.add(path+"copy.png")
    }
    if(step===6){
        const p=backend.pixel(true,212,168)
        console.log("export readback",w.meta.w,w.meta.h,p)
        if(w.meta.w!==3600||w.meta.h!==2400||p.length!==3||p[0]!==p[1]||p[1]!==p[2]){Qt.exit(21);return}
        w.openDoc(0)
    }
    if(step===7){
        if(w.current!==0||w.cursor!==2||w.dirty||!w.docs[0].target){Qt.exit(22);return}
        w.saveDoc(false)
    }
    if(step===8){console.log("save / export / failure recovery / reload passed");stop();Qt.exit(w.dirty?23:0)}
    step++
 }
 function race(){
    interval=90
    if(step===-1){w.openDoc(0);step=0;return}
    if(w.busy)return
    if(w.dialog){console.error("unexpected",w.dialog,w.failure);Qt.exit(6);return}
    if(step===0){
        if(w.meta.w!==3600){Qt.exit(7);return}
        w.select("gauss")
        for(let i=0;i<20;i++){w.change(1,(i+1)*.1);w.update()}
        w.openDoc(1);w.openDoc(0);w.openDoc(2);step++;return
    }
    if(step===1){
        if(w.current!==2){Qt.exit(8);return}
        w.select("gray");w.apply();w.removeCurrent();step++;return
    }
    console.log("race complete",w.current,w.docs.length,w.result.pw)
    stop();Qt.exit(w.current===2&&w.docs.length===4&&w.result.pw?0:9)
 }
 onTriggered:{
  if(job==="keyboard"){
    if(step===-1){w.openDoc(0);interval=220}
    if(step===0){workspace.forceActiveFocus();event("apply","focus")}
    if(step===1){save("keyboard");event("apply","key",Qt.Key_Return)}
    if(step===2){console.log("enter",w.cursor);if(w.cursor!==1){Qt.exit(30);return}w.select("gauss");w.compare=true;w.parallel=true}
    if(step===3){save("paired");stop();Qt.quit()}
    step++;return
  }
  if(job==="flow"){flow();return}
  if(job==="native"){
    if(step<0){w.showMaximized();w.openDoc(0);step=0;return}
    if(w.busy)return
    console.log("maximized",w.width,w.height,w.screen.devicePixelRatio,w.visibility)
    save(job);stop();Qt.quit();return
  }
  if(job==="race"){race();return}
  if(step===-20){stop();w.close();Qt.quit();return}
  if(job==="motion"){motion();return}
  if(job.endsWith("bench")){bench();return}
  if(job==="check"){
    if(step<0){w.openDoc(0);w.route(1);step++;return}
    if(lab.computing)return
    stop();verify();return
  }
  if(job==="course"){
    interval=130
    if(w.busy||w.saving||lab.computing)return
    if(w.dialog||lab.error){console.error(w.failure,lab.error);Qt.exit(90);return}
    const path=testRoot.toString()
    console.log("step",step,w.result.pw,w.result.ph)
    if(step===-1)w.add(path+encodeURIComponent("示例 角标.png"))
    if(step===0){w.select("draw")}
    if(step===1){
      event("canvas","press",.4,.5);event("canvas","move",.6,.5);event("canvas","release",.6,.5)
      if(!w.shape){Qt.exit(91);return}
      w.apply()
    }
    if(step===2){w.select("crop");w.numbers=[200,100,2000,1000];w.apply()}
    if(step===3){w.select("transform");w.apply()}
    if(step===4){
       if(w.result.pw!==1000||w.result.ph!==2000){Qt.exit(92);return}
       w.loadObject(w.objects[0])
    }
    if(step===5){
       event("canvas","press",.5,.5);event("canvas","move",.53,.5);event("canvas","release",.53,.5)
       if(!w.shape||w.shape.y<=w.hist[0].object.y){Qt.exit(93);return}
       w.apply()
    }
    if(step===6){
       w.jump(3);w.jump(4);w.exporting=true;w.writeTo(path+"out.png")
    }
    if(step===7){if(!w.dirty){Qt.exit(94);return}w.add(path+"out.png")}
    if(step===8){
       if(w.meta.w!==1000||w.meta.h!==2000){Qt.exit(95);return}
       w.select("grow")
    }
    if(step===9){
       event("canvas","press",.01,.2);event("canvas","release",.01,.2)
       if(w.pending){Qt.exit(96);return}
       event("canvas","press",.5,.5);event("canvas","release",.5,.5)
    }
    if(step===10){
       if(w.result.report.pixels<1900000){Qt.exit(97);return}
       w.apply();w.exporting=true;w.writeTo(path+"mask.png")
    }
    if(step===11)w.add(path+"mask.png")
    if(step===12&&!w.result.full){w.route(2);return}
    if(step===12){
       if(w.result.bins[3][0]+w.result.bins[3][255]!==2000000){Qt.exit(98);return}
       w.route(1);lab.clear();lab.pair=true;lab.testFile=w.docs[w.current].url;lab.refresh()
    }
    if(step===13){
       if(lab.rows.length!==9||lab.rows[0].psnr!==Infinity){Qt.exit(99);return}
       w.route(0);w.openDoc(5)
    }
    if(step===14){
       if(w.cursor!==4||w.objects.length!==1||!w.dirty){Qt.exit(100);return}
       w.closeCurrent(true)
       if(w.dialog!=="quit"){Qt.exit(101);return}
       w.dismiss();console.log("course flow passed");stop();Qt.exit(0)
    }
    step++;return
  }
  if(job.startsWith("4F")){
    if(w.busy||lab.computing)return
    if(w.dialog||lab.error){console.error(w.failure,lab.error);Qt.exit(85);return}
    if(step===-1){
     if(job==="4F-native")w.showMaximized()
     if(job==="4F-light")w.theme=1
     if(job==="4F-flat"){w.transparency=true;w.reduce=true}
     w.openDoc(0)
    }
    if(step===0){
     console.log("window",w.width,w.height,w.screen.devicePixelRatio,"flat",w.flat,"reduce",w.reduce)
     save(job+"-studio");w.select("sharp")
    }
    if(step===1){
      event("slider-邻域","press",.45);event("slider-邻域","move",.66);event("slider-邻域","release",.66);w.update()
    }
    if(step===2){
      console.log("kernel",w.numbers[0]);if(w.numbers[0]===5){Qt.exit(86);return}
      w.compare=true;save(job+"-filter");w.apply();w.notice="";w.parallel=true
    }
    if(step===3){save(job+"-paired");w.compare=false;w.route(1)}
    if(step===4){if(lab.rows.length!==9){Qt.exit(87);return}save(job+"-lab");lab.selected=7}
    if(step===5){save(job+"-sharp");stop();Qt.quit()}
    step++;return
  }
  if(job==="4E"){
    if(w.busy||w.saving)return
    if(w.dialog){console.error(w.failure);Qt.exit(80);return}
    function draw(x,y,a,b){event("canvas","press",x,y);event("canvas","move",a,b);event("canvas","release",a,b)}
    if(step===-1)w.openDoc(0)
    if(step===0)w.select("draw")
    if(step===1)draw(.28,.51,.39,.25)
    if(step===2){w.apply();w.select("draw",false,1)}
    if(step===3)draw(.58,.17,.74,.32)
    if(step===4){w.apply();w.select("draw",false,2)}
    if(step===5)draw(.47,.28,.52,.28)
    if(step===6){w.apply();w.select("text");w.label="冰碛湖  ·  Moraine Lake";w.change(0,94)}
    if(step===7)draw(.20,.73,.20,.73)
    if(step===8){w.apply();w.select("text",false,1);w.change(0,88)}
    if(step===9)draw(.56,.26,.56,.26)
    if(step===10){w.apply();w.notice="";if(w.objects.length!==5){Qt.exit(81);return}w.loadObject(w.objects[0]);work.zoom(1.1);work.dx=10}
    if(step===11){save("selected");draw(.3,.3,.35,.34)}
    if(step===12){w.apply();w.loadObject(w.objects[1]);w.deleteObject();console.log("after delete",w.objects.length);if(w.objects.length!==4){Qt.exit(82);return}w.jump(6)}
    if(step===13){w.jump(7);w.jump(6);w.openDoc(1)}
    if(step===14)w.openDoc(0)
    if(step===15){w.notice="";console.log("objects",JSON.stringify(w.objects));if(w.objects.length!==5){Qt.exit(83);return}save("annotations");w.exporting=true;w.writeTo(backend.evidence("annotated.png"))}
    if(step===16){stop();Qt.exit(w.notice.includes("失败")?84:0)}
    step++;return
  }
  if(job==="4D"){
    if(w.busy)return
    if(w.dialog){console.error(w.failure);Qt.exit(70);return}
    if(step===-1)w.openDoc(0)
    if(step===0)w.select("manual")
    if(step>=1&&step<=3){console.log(w.op,JSON.stringify(w.result.report));save(w.op);w.select(["","global","otsu","grow"][step])}
    if(step===4){event("canvas","press",.5,.8);event("canvas","release",.5,.8)}
    if(step===5){console.log("grow",JSON.stringify(w.result.report));save("grow");stop();Qt.exit(w.result.report.pixels>0?0:71)}
    step++;return
  }
  if(job==="4C"){
    if(w.busy)return
    if(w.dialog){console.error(w.failure);Qt.exit(65);return}
    if(step===-1)w.openDoc(0)
    if(step===0){w.select("morph",false,2);w.change(3,1);w.update()}
    if(step===1){save("opening");w.select("line",false,2)}
    if(step===2){save("local");w.select("hough")}
    if(step===3){console.log("lake lines",w.result.report.count);save("hough");w.add(backend.evidence("targets.png"))}
    if(step===4)w.select("hough",false,1)
    if(step===5){w.change(0,28);w.change(1,50);w.change(2,90);w.change(3,80);w.change(4,120);w.update()}
    if(step===6){console.log("circle",w.result.report.objects);save("circle");stop();Qt.exit(w.result.report.count===1?0:66)}
    step++;return
  }
  if(job==="4B"){
    if(w.busy)return
    if(w.dialog){console.error(w.failure);Qt.exit(61);return}
    if(step===-1)w.openDoc(0)
    if(step===0)w.select("crop")
    if(step===1){event("cropArea","press",.24,.18);event("cropArea","move",.75,.77);event("cropArea","release",.75,.77);console.log("crop",w.numbers)}
    if(step===2){if(!w.edited||!w.numbers[0]){Qt.exit(62);return}save("crop");w.apply()}
    if(step===3){w.select("transform");w.apply()}
    if(step===4){w.select("resize");w.change(2,50);w.apply()}
    if(step===5){console.log("chain",w.result.pw,w.result.ph);w.select("equal");w.compare=true}
    if(step===6){w.notice="";save("compare");w.route(2)}
    if(step===7){save("analysis");stop();Qt.quit()}
    step++;return
  }
  if(job==="4A"){
    if(w.busy||lab.computing||w.saving)return
    if(w.dialog||lab.error){console.error(w.failure,lab.error);Qt.exit(50);return}
    if(step===-1){w.showMaximized();w.openDoc(0)}
    if(step===0){w.select("sharp");w.change(0,7);w.update()}
    if(step===1){save("studio");w.apply();w.jump(0);w.jump(1);w.notice="";w.route(1)}
    if(step===2){if(lab.rows.length!==9){Qt.exit(51);return}save("results");lab.selected=7}
    if(step===3){save("sharp");w.saving=true;backend.exportLab(backend.evidence("lake.csv"))}
    if(step===4){stop();Qt.quit()}
    step++;return
  }
  if(step>=0){
    if(job==="panels")save("tool-"+keys[step]+(step===14?"-circle":""))
    else if(job==="dialogs")save(modals[step])
    else if(job==="all"||job==="light")save(folder+names[step])
    else{save(job);Qt.quit();return}
  }
  step++
  if(!step){if(job==="light")w.theme=1;if(job!=="all"&&job!=="light")w.openDoc(0)}
  if(job==="panels"){
    if(step>=keys.length){Qt.quit();return}
    w.select(keys[step],false,step===14?1:0)
  }else if(job==="dialogs"){
    if(step>=modals.length){Qt.quit();return}
    w.dialog=modals[step]
  }else if(job==="all"||job==="light"){
   if(step===1)w.openDoc(0)
   if(step===2)w.select("gauss")
   if(step===3){w.select("tone",true);w.change(0,.75);w.compare=true}
   if(step===4){w.compare=false;w.select("tone",true);w.route(1)}
   if(step===5)lab.selected=7
   if(step===6)w.route(2)
   if(step===7)w.help()
   if(step===8){w.route(0);w.dialog="settings"}
   if(step===9)w.dialog="export"
   if(step===10){w.dialog="";step=-20;interval=400;return}
  }
 }
}
