import QtQuick
import QtQuick.Window
import QtCore
import "Session.js" as Session
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs
import "Tools.js" as D
ApplicationWindow {
 id:w
 title:"Luma Studio"
 visible:true;flags:Qt.Window|Qt.FramelessWindowHint|Qt.WindowMinMaxButtonsHint|(captureMode?(Qt.WindowStaysOnBottomHint|Qt.WindowDoesNotAcceptFocus|Qt.Tool):0)
 width:captureMode?Number(captureMode.split(",")[0]):Math.min(1536,Screen.desktopAvailableWidth*.86)
 height:captureMode?Number(captureMode.split(",")[1]):Math.min(920,Screen.desktopAvailableHeight*.86)
 minimumWidth:640;minimumHeight:360
 x:0;y:0
 color:base
 font.family:"Microsoft YaHei UI";font.pixelSize:13
 property int theme:0
 readonly property bool dark:theme===0||theme===2&&Application.styleHints.colorScheme===Qt.Dark
 property bool reduce:false
 readonly property bool seven:(captureMode.split(",")[2]||"").startsWith("7")
 readonly property bool stage6Test:seven||(captureMode.split(",")[2]||"").startsWith("6")
 readonly property bool still:reduce||!!captureMode&&!stage6Test
 property bool transparency:false
 property real glass:75
 property bool legacy:Application.arguments.includes("--legacy")
 property real bevel:3.5
 property real bend:2.4
 property real rim:.9
 property real lift:1.6
 property bool shaderFailed:false
 readonly property bool flat:transparency || shaderFailed || workspace.GraphicsInfo.api===GraphicsInfo.Software || Application.arguments.includes("--flat")
 readonly property color ink:dark?"#f0f3f8":"#162436"
 readonly property color muted:dark?"#b6c0cc":"#506076"
 readonly property color panel:dark?"#23262b":"#f7faff"
 readonly property color base:dark?"#121315":"#e4e9ee"
 readonly property color field:dark?"#181b20":"#ffffff"
 readonly property color line:dark?"#23ebf1ff":"#21243d5b"
 readonly property color hover:dark?"#1af1f6ff":"#1305478a"
 readonly property color pressed:dark?"#546074":"#afd3f7"
 readonly property color pick:dark?"#3b4856":"#d0e8ff"
 readonly property color accent:dark?"#7bc3ff":"#065cb8"
 readonly property color track:dark?"#626f7f":"#afbfce"
 readonly property bool compact:height<856
 readonly property bool narrow:width<1180
 property int page:-1
 property bool compare:false
 property bool hold:false
 property bool space:false
 property bool inspector:true
 property bool thumbnails:true
 property bool live:true
 property bool quitting:false
 property int channel:0
 property int current:-1
 property int rev:0
 property int tool:4
 property string op:"tone"
 property int mode:0
 property bool full:false
 property bool locked:true
 readonly property int iw:result.full?result.iw||1:meta.w||1
 readonly property int ih:result.full?result.ih||1:meta.h||1
 property var params:D.specs(op,mode,iw,ih)
 property var numbers:[0,0,0,0,0,0]
 property real sx:.5
 property real sy:.55
 property string label:"雪峰"
 property string mark:"#ffd452"
 property var meta:({})
 property var result:({})
 property var hist:[]
 property int cursor:0
 property int saved:0
 property bool dirty:false
 property bool restoring:false
 property bool pending:false
 property bool canApply:["select","move","pick"].indexOf(op)<0
 property bool overlay:true
 readonly property bool marking:op==="draw"||op==="text"
 property var shape:null
 readonly property var objects:Session.resolve(hist.slice(0,cursor)).filter(s=>s.object)
 function setShape(o){
  shape=o;pending=!!o;edited=pending
  if(!timer.running)timer.start()
 }
 function loadObject(item){
  if(edited){say("请先应用或取消当前草稿");return}
  restoring=true;select(item.key,false,item.mode);restoring=false
  shape=item.object;numbers=item.v;label=item.label;mark=item.color;pending=false;edited=false;update()
 }
 function deleteObject(){
  if(!shape||cursor>=64)return
  const item=snapshot();item.removed=true
  Session.branch(w,item);shape=null;update()
 }
 function styleChanged(){
   pending=!!shape;edited=pending
   if(!timer.running)timer.start()
 }
 readonly property bool rotationTooLarge:{
    if(op!=="transform"||mode)return false
    const a=(numbers[0]||0)*Math.PI/180,c=Math.abs(Math.cos(a)),s=Math.abs(Math.sin(a))
    return Math.ceil(iw*c+ih*s-1e-8)*Math.ceil(ih*c+iw*s-1e-8)>50000000
 }
 property bool invalid:rotationTooLarge||(op==="text"&&!backend.validLabel(label,mode))||(op==="hough"&&!mode&&numbers[3]>=numbers[4])||(op==="resize"&&numbers[0]*numbers[1]>50000000)||(op==="canny"&&numbers[0]>=numbers[1])||(op==="hough"&&mode===1&&numbers[1]>=numbers[2])
 property var docs:[
  {title:"冰碛湖晨光.jpg",url:asset("Moraine.jpg")},
  {title:"湖畔木舟.jpg",url:asset("thumb2.jpg")},
  {title:"雪峰倒影.jpg",url:asset("thumb4.jpg")},
  {title:"山间小屋.jpg",url:asset("thumb0.jpg")},
  {title:"日照金山.jpg",url:asset("thumb6.jpg")}]
 property string filename:current>=0?docs[current].title:""
 property string notice:""
 property string dialog:""
 property bool studyAvailable:false
 property int helpIndex:0
 onHelpIndexChanged:if(page===3){studyAvailable=false;backend.study(D.pages[helpIndex][0])}
 property bool toSaveCSV:false
 property bool referenceChooser:false
 property var sampleColor:[]
 property int xx:0
 property int yy:0
 function asset(file){return Qt.resolvedUrl("qrc:/assets/images/"+file)}
 function frame(key){return rev?backend.frameUrl(key):""}
 function say(str){notice=str;noticeTime.restart()}
 property int loading:-1
 property int targetPage:0
 property bool busy:false
 property bool edited:false
 property bool parallel:false
 property bool saving:false
 property bool exiting:false
 property bool closeAfter:false
 property bool exporting:false
 property url destination
 property string failure:""
 property var recent:[]
 property var nextTool:null
 property bool picking:picker.visible||writer.visible||projectDialog.visible||layers.picking
 property bool rememberSettings:!captureMode&&!Application.arguments.includes("--check")
 Settings{
  id:prefs
  category:w.rememberSettings?"studio":"review"
  property int theme:0
  property real glass:75
  property bool reduce:false
  property bool flat:false
  property string recent:"[]"
  property string tuning:"[3.5,2.4,0.9,1.6]"
 }
 function loadPrefs(){
  if(!rememberSettings)return
  theme=prefs.theme;glass=prefs.glass;reduce=prefs.reduce;transparency=prefs.flat
  const v=JSON.parse(prefs.tuning)
  bevel=v[0];bend=v[1];rim=v[2];lift=v[3]
  recent=JSON.parse(prefs.recent)
 }
 function savePrefs(){
  if(!rememberSettings)return
  prefs.theme=theme;prefs.glass=glass;prefs.reduce=reduce;prefs.flat=transparency
  prefs.recent=JSON.stringify(recent);prefs.tuning=JSON.stringify([bevel,bend,rim,lift]);prefs.sync()
 }
 readonly property string layerId:layers.active
 readonly property string mode5:layers.mode
 Layers{id:layers}
 function snapshot(){let c=Session.snapshot(w);if(layers.rows.length)c.target=layers.active;return c}
 function remember(){if(current>=0)layers.rememberTools(docs[current]);Session.remember(w,work)}
 function unsaved(){remember();return !!layers.draft||!!layers.commit||docs.some(d=>d.state&&(d.state.dirty||d.state.edited))}
 function update(preciseTone=false){
  timer.stop()
  if(current<0||loading>=0||restoring||invalid&&pending)return false
  const d=docs[current]
  pipeline.prune(Session.id(d),hist.filter(c=>c.uid).map(c=>c.uid).concat([layers.draft?.uid||layers.commit?.uid||""]))
  busy=true
  if(captureMode.endsWith("bench")){driver.submitted(pipeline.nextSerial());driver.log("submit")}
  Session.requestPlan(pipeline,Session.id(d),d.version,d.url,layers.commit?hist.slice(0,cursor).concat([layers.commit]):hist.slice(0,cursor),layers.refining?Object.assign({},layers.draft,{inspect:layers.proofMode}):layers.draft||(live&&pending&&op!=="crop"?snapshot():{}),preciseTone||full||op==="select"||marking||op==="crop"||op==="grow")
  return true
 }
 function change(index,n){
  const arr=numbers.slice();arr[index]=n
  if(op==="crop"){
    arr[2]=Math.min(iw-arr[0],arr[2]);arr[3]=Math.min(ih-arr[1],arr[3])
  }
  if(op==="resize"){
    const scale=index===2?n/100:index===0?n/iw:n/ih
    if(index===2||locked){
      arr[0]=Math.max(1,Math.round(iw*scale));arr[1]=Math.max(1,Math.round(ih*scale))
      if(Math.max(arr[0],arr[1])>50000){say("单边最多 50000 像素");return}
    }
    arr[2]=Math.round(arr[0]/iw*100)
  }
  numbers=arr;pending=marking?!!shape:op!=="grow"||sx>=0;edited=pending
  if(invalid){pipeline.cancel();busy=false;timer.stop();return}
  if(op==="tone"&&live&&!full&&!cursor)settleTone.restart()
  if(op!=="crop"&&!timer.running)timer.start()
 }
 property var continuation:null
 function guardLayer(action){continuation=action;dialog="layerDraft"}
 function continueEdit(apply){
  dialog=""
  if(apply)layers.applyDraft()
  else layers.cancelLayer()
 }
 function held(){
  if(!layers.readOnly)return false
  say("请等待当前操作完成，或按 Esc 取消");return true
 }
 function choose(key,preset=false,sub=0){
  if(held())return
  if(layers.draft&&(!captureMode||stage6Test)){guardLayer(()=>choose(key,preset,sub));return}
  if(key===op&&sub!==mode&&["resize","flip","transform","line","morph","manual","global","otsu","grow"].includes(op)){mode=sub;pending=op!=="grow"||sx>=0;edited=pending;update();return}
  if(edited){nextTool=[key,preset,sub];dialog="draft";return}
  select(key,preset,sub)
 }
 function select(key,preset=false,sub=0){
  if(layers.commit&&!restoring)return
  const i=D.tools.findIndex(t=>t[2].includes(key))
  if(i<0)return
  layers.resetDraft()
  tool=i;op=key;mode=sub;overlay=true;shape=null
  if(key==="text"&&!backend.validLabel(label,sub))label=sub?"山":"雪峰"
  numbers=preset?[.35,18,-32,26,-8,12]:D.specs(key,sub,iw,ih).map(s=>s[4])
  if(key==="grow")sx=-1
  if(key==="crop"||key==="select")compare=false
  edited=false;pending=canApply&&!marking&&key!=="grow"&&(key!=="tone"||preset);live=true;update()
 }
 function pickTool(index){if(held())return;if(!index&&!layers.draft)layers.mode="rect";inspector=true;workspace.forceActiveFocus();choose(D.tools[index][2][0])}
 function openDoc(index,requestedPage=0){
  if(held())return
  if(layers.draft&&(!captureMode||stage6Test)){guardLayer(()=>openDoc(index,requestedPage));return}
  if(index<0||index>=docs.length||saving)return
  failure=""
  settleTone.stop();layers.abort();timer.stop();remember();targetPage=requestedPage
  if(current===index){loading=-1;page=requestedPage;busy=false;update();if(page===1)lab.refresh();return}
  loading=index;busy=true
  if(docs[index].project&&!docs[index].state)pipeline.readProject(Session.id(docs[index]),docs[index].url)
  else Session.request(pipeline,docs[index])
 }
 Connections{
  target:backend
  function onStudyReady(){if(w.page===3){w.rev++;w.studyAvailable=true}}
  function onReady(id,info,preview){
   if(w.loading>=0){
    const doc=w.docs[w.loading]
    if(id!==Session.id(doc))return
    layers.restoreTools(doc);lab.reset()
    if(info.converted)w.say("已将 JPEG 转为 sRGB 工作色彩，原文件保留")
    Session.restore(w,work,w.loading,info);w.loading=-1
    w.page=w.targetPage;workspace.forceActiveFocus();if(w.page===1)lab.refresh()
    if(id.startsWith("file:")&&!doc.project){
     w.recent=[id].concat(w.recent.filter(v=>v!==id)).slice(0,6)
     w.savePrefs()
    }
   }
   if(w.current<0||id!==Session.id(w.docs[w.current]))return
   if(w.meta.pw!==info.pw||w.meta.ph!==info.ph)w.meta=info
   driver.log("modelBegin");w.busy=false
   const next=JSON.parse(JSON.stringify(preview));driver.log("parsed")
   w.result=next;driver.log("assigned");layers.setRows(next.report||{});driver.log("model");layers.delivered();driver.log("history");w.rev++;driver.log("ready");if(stage6Test)driver.version("result-"+w.cursor,true);w.sampleColor=[]
   if(captureMode.endsWith("bench"))driver.delivered(preview.ms)
   if(w.continuation&&!layers.commit&&!layers.draft&&!w.dialog){
    const action=w.continuation;w.continuation=null;Qt.callLater(action)
   }
   if(!w.pending&&["crop","resize"].includes(w.op))w.numbers=w.params.map(s=>s[4])
  }
 }
 Connections{
  target:pipeline
  function onProjectRead(id,state,error){
   if(w.loading<0||Session.id(w.docs[w.loading])!==id)return
   if(error){w.failure=error;w.dialog="error";w.docs=w.docs.filter((d,i)=>i!==w.loading);w.loading=-1;w.busy=false;w.say(error);w.exiting=false;if(w.current>=0)w.update();return}
   const doc=w.docs[w.loading]
   doc.state={full:true,locked:true,hist:state.hist,cursor:state.cursor,saved:state.cursor,dirty:false,
    draft:{key:"select",mode:0,v:[],color:"#ffd452",label:"标注",overlay:true,sx:.5,sy:.5},
    pending:false,edited:false,live:true,compare:false,parallel:false,factor:1,dx:0,dy:0,divider:.5}
   doc.layerId=state.active;doc.mode5="move";doc.projectTarget=doc.url
   Session.request(pipeline,doc)
  }
  function onProjectWritten(error){
   w.saving=false;w.writingProject=false
   if(error){w.reportSaveFailure(error);return}
   w.docs[w.current].projectTarget=w.projectURL
   if(!w.snapshotCurrent()){w.dirty=true;w.closeAfter=false;w.exiting=false;w.say("已保存上一版，当前修改尚未保存");return}
   w.saved=w.cursor;w.dirty=false;w.say("可编辑工程已保存")
   if(w.closeAfter)w.removeCurrent()
  }
  function onFailed(id,error){
    w.continuation=null
    if(layers.commit||layers.draft){
     const pending=layers.pendingCount;layers.abort();w.busy=false
     w.failure=error+(pending>1?"。后续 "+(pending-1)+" 笔依赖此结果，已停止。":"")
     w.dialog="editError";w.update();return
    }
    w.busy=false;w.loading=-1;w.failure=error;w.dialog="error"
  }
  function onWritten(error){
    w.saving=false
    if(error){w.reportSaveFailure(error);return}
    if(!w.exporting&&!w.snapshotCurrent()){w.closeAfter=false;w.exiting=false;w.say("已写入上一版，当前修改尚未保存");return}
    if(!w.exporting&&!w.hasProject){w.docs[w.current].target=w.destination;w.saved=w.cursor;w.dirty=false}
    w.say(w.exporting?"已导出全分辨率副本":"已保存已提交版本")
    if(w.closeAfter)w.removeCurrent()
  }
 }
 function add(url){
  const t=url.toString()
  if(!t.startsWith("file:")){say("请使用本地图片");return}
  let idx=docs.findIndex(d=>Session.id(d).toLowerCase()===t.toLowerCase())
  if(idx<0){idx=docs.length;docs=docs.concat([{url:url,project:t.toLowerCase().endsWith(".luma"),title:decodeURIComponent(t.split("/").pop())}])}
  openDoc(idx)
 }
 function apply(){
  if(invalid||!pending||loading>=0)return
  if(layers.rows.length&&!marking&&!["crop","resize","transform","flip"].includes(op)&&(layers.current.locked||layers.current.role==="object")){say("请选择未锁定的像素图层");return}
  if(op==="hough"&&!overlay){say("请先开启绘制叠加");return}
  if(cursor>=64){say("已达到 64 步，请另存后重新打开");return}
  timer.stop();live=true;Session.branch(w);shape=null;update();say("已应用"+D.names[op])
 }
 function jump(n){
  if(held())return
  if(layers.draft&&(!captureMode||stage6Test)){guardLayer(()=>jump(n));return}
  if(n<0||n>hist.length||loading>=0)return
  layers.abort();shape=null;cursor=n;dirty=saved!==cursor;pending=false;edited=false
  if(op==="text"&&invalid)label="山"
  if(invalid)numbers=params.map(s=>s[4])
  update()
 }
 function cancelDraft(){shape=null;if(op==="text"&&invalid)label="山";if(op==="grow")sx=-1;numbers=params.map(s=>s[4]);edited=false;pending=false;update()}
 function dismiss(){
  if(dialog){failure="";continuation=null;dialog="";exiting=false;closeAfter=false;return}
  if(loading>=0){pipeline.cancel();loading=-1;busy=false;update();return}
  if(layers.cancelLayer()){continuation=null;return}
  if(compare)compare=false
  else if(page>0)route(0)
  else if(pending)cancelDraft()
 }
 function closeCurrent(all){
  if(held())return
  if(layers.draft){guardLayer(()=>closeCurrent(all));return}
  if(saving)return
  if(loading>=0){pipeline.cancel();loading=-1;busy=false}
  exiting=all;remember()
  if(current>=0&&(dirty||edited||layers.draft||layers.commit)){dialog="quit";return}
  removeCurrent()
 }
 function removeCurrent(){
  closeAfter=false;dialog="";timer.stop();pipeline.cancel();busy=false
  const idx=current;if(idx>=0)pipeline.release(Session.id(docs[idx]));layers.abort()
  current=-1;page=-1;dirty=false;edited=false;pending=false;compare=false;rev=0;meta={};result={};layers.rows=[];hist=[];cursor=0
  if(idx>=0)docs=docs.filter((d,i)=>i!==idx)
  if(exiting){
   const next=docs.findIndex(d=>d.state&&(d.state.dirty||d.state.edited))
   if(next<0){quitting=true;close();return}
   current=next;layers.restoreTools(docs[next])
   Session.restore(w,work,next,docs[next].meta)
   page=0;dialog="quit";update()
  }else if(docs.length)openDoc(Math.min(Math.max(0,idx),docs.length-1))
 }
 function saveDoc(asNew,thenClose=false){
  if(held())return
  if(layers.draft){guardLayer(()=>saveDoc(asNew,thenClose));return}
  if(current<0||saving||loading>=0)return
  if(thenClose&&(layers.draft||layers.commit)){say("请先应用或取消图层草稿");exiting=false;return}
  if(thenClose&&hasProject){saveProject(false,true);return}
  if(edited&&!thenClose){
   nextTool=[asNew];dialog="saveDraft";return
  }
  if(edited){
   if(invalid||cursor>=64||op==="hough"&&!overlay){say("请先处理当前参数");return}
   apply()
  }
  closeAfter=thenClose;exporting=false;toSaveCSV=false
  const d=docs[current]
  if(!asNew&&d.target)writeTo(d.target)
  else writer.open()
 }
 readonly property bool hasProject:current>=0&&(!!docs[current].project||!!docs[current].projectTarget||hist.some(h=>h.key==="layer"))
 property bool writingProject:false
 property url projectURL
 function saveProject(asNew=false,thenClose=false){
  if(held())return
  if(layers.draft){guardLayer(()=>saveProject(asNew,thenClose));return}
  if(current<0||saving||loading>=0)return
  if(edited){
   if(invalid||cursor>=64){say("请先修正参数或释放历史空间");return}
   continuation=()=>saveProject(asNew,thenClose);dialog="applyFirst";return
  }
  if(layers.draft||layers.commit||busy){say("请先应用或取消草稿，等预览完成再保存工程");exiting=false;closeAfter=false;return}
  remember();closeAfter=thenClose
  const target=docs[current].projectTarget
  if(target&&!asNew)writeProject(target)
  else projectDialog.open()
 }
 property var writingState:null
 function recordWrite(){
  writingState={id:Session.id(docs[current]),cursor:cursor,hist:hist,layer:layers.active}
 }
 function snapshotCurrent(){
  return current>=0&&writingState&&writingState.id===Session.id(docs[current])&&writingState.cursor===cursor&&writingState.hist===hist&&writingState.layer===layers.active
 }
 function reportSaveFailure(error){
  closeAfter=false;exiting=false
  if(!captureMode||stage6Test){failure=error;dialog="writeError"}else say(error)
 }
 function writeProject(file){
  recordWrite()
  const d=docs[current]
  if(docs.some((other,i)=>i!==current&&[other.url,other.projectTarget].some(u=>u&&u.toString().toLowerCase()===file.toString().toLowerCase()))){
   say("目标正被其他文档使用");closeAfter=false;exiting=false;return
  }
  writingProject=true;saving=true;projectURL=file
  pipeline.saveProject(Session.id(d),d.url,d.version,file,{hist:hist,cursor:cursor,active:layers.active,width:meta.w,height:meta.h})
 }
 FileDialog{id:projectDialog;fileMode:FileDialog.SaveFile;defaultSuffix:"luma";nameFilters:["可编辑工程 (*.luma)"]
  onAccepted:w.writeProject(selectedFile)
  onRejected:{w.closeAfter=false;w.exiting=false}
 }
 function writeTo(file){
  const url=file.toString().toLowerCase()
  if(docs.some(d=>Session.id(d).toLowerCase()===url || ((d!==docs[current]||exporting)&&d.target&&d.target.toString().toLowerCase()===url))){
   say("请另选路径，保留源文件和已有文档");exiting=false;closeAfter=false;return
  }
  if(toSaveCSV){saving=true;backend.exportLab(file);return}
  recordWrite();destination=file;saving=true
  pipeline.write(docs[current].url,docs[current].version,Session.resolve(hist.slice(0,cursor)),destination)
 }
 function route(index){
  if(layers.draft&&index!==page){guardLayer(()=>route(index));return}
  if(held())return
  if(current<0&&docs.length)openDoc(0)
  if(current<0)return
  if(index===2&&invalid){say("请先修正参数");return}
  if(index===2&&!full){full=true;update()}
  if(index===3){studyAvailable=false;backend.study(D.pages[helpIndex][0])}
  page=index
  if(page===1)lab.requestRefresh()
  workspace.forceActiveFocus()
 }
 function chooseRef(){referenceChooser=true;picker.open()}
 function help(){
   let index=D.pages.findIndex(p=>p[0]===op)
   if(index<0){say(D.tips[op]);return}
   helpIndex=index;route(3)
 }
 function exportCopy(){if(saving||held())return;if(layers.draft){guardLayer(()=>exportCopy());return}if(current>=0&&loading<0){toSaveCSV=page===1;exporting=true;closeAfter=false;if(toSaveCSV){if(!lab.rows.length){say("请先运行实验");return}writer.open()}else dialog="export"}}
 readonly property bool expanded:visibility===Window.Maximized||visibility===Window.FullScreen
 function maximize(){if(expanded)showNormal();else showMaximized()}
 function openFiles(){referenceChooser=false;picker.open()}
 function hidePanels(){const show=!inspector&&!thumbnails;inspector=show;thumbnails=show}
 Timer{id:settleTone;interval:280;onTriggered:{
  if(w.op==="tone"&&w.pending&&w.edited&&w.live&&!w.full&&!w.cursor&&!w.result.full&&w.loading<0&&!w.dialog){
   if(w.busy)restart();else w.update(true)
  }
 }}
 Timer{id:timer;interval:30;onTriggered:{if(w.busy)restart();else w.update()}}
 Timer{id:noticeTime;interval:2200;onTriggered:w.notice=""}
 onClosing:e=>{
  savePrefs()
  if(saving){e.accepted=false;return}
  if(!quitting&&!captureMode&&layers.readOnly){e.accepted=false;held();return}
  if(!quitting&&!captureMode&&unsaved()){e.accepted=false;closeCurrent(true)}
 }
 onActiveChanged:if(!active){space=false;hold=false;if(layers.painting)layers.cancelGesture()}
 FileDialog{
  id:picker;fileMode:w.referenceChooser?FileDialog.OpenFile:FileDialog.OpenFiles
  nameFilters:w.referenceChooser?["图片 (*.png *.jpg *.jpeg *.bmp)"]:["图像与工程 (*.png *.jpg *.jpeg *.bmp *.luma)","Luma 工程 (*.luma)"]
  onAccepted:{
    if(w.referenceChooser)lab.setRef(selectedFile)
    else for(const f of selectedFiles)w.add(f)
  }
 }
 FileDialog{
  id:writer;fileMode:FileDialog.SaveFile
  defaultSuffix:w.toSaveCSV?"csv":"png"
  nameFilters:w.toSaveCSV?["实验数据和 PNG (*.csv)"]:["PNG 图片 (*.png)"]
  onAccepted:w.writeTo(selectedFile)
  onRejected:{w.closeAfter=false;w.exiting=false}
 }
 Commands{id:commands;host:w;view:work}
 Item{
  id:workspace;anchors.fill:parent;focus:true;enabled:!w.saving||w.writingProject&&!w.closeAfter
  Keys.onPressed:e=>{if(w.dialog||commands.typing||w.page!==0)return;if(e.key===Qt.Key_Space)w.space=true;else if(e.key===Qt.Key_Backslash)w.hold=true}
  Keys.onReleased:e=>{if(e.key===Qt.Key_Space)w.space=false;else if(e.key===Qt.Key_Backslash)w.hold=false}
  Rectangle{anchors.fill:parent;color:w.base;Behavior on color{ColorAnimation{duration:w.reduce?0:180}}}
  Item{
   id:content;enabled:!w.dialog&&w.loading<0;anchors{top:bar.bottom;bottom:parent.bottom;left:parent.left;right:parent.right}
   Welcome{anchors.fill:parent;visible:w.page<0}
   Workbench{id:work;anchors.fill:parent;visible:w.page===0}
   Lab{id:lab;anchors.fill:parent;visible:w.page===1}
   Analysis{id:analysis;anchors.fill:parent;visible:w.page===2}
   Library{anchors.fill:parent;visible:w.page===3}
   NumberAnimation{id:pageIn;target:content;property:"opacity";from:.66;to:1;duration:230;easing.type:Easing.OutCubic}
   Connections{target:w;function onPageChanged(){if(!w.still)pageIn.restart()}}
  }
  Rectangle{
   id:bar;enabled:!w.dialog&&w.loading<0;width:parent.width;height:48;color:w.dark?"#282b30":"#f7faff"
   Rectangle{id:headerBase;anchors.fill:parent;gradient:Gradient{
    GradientStop{position:0;color:w.dark?"#2d3036":"#f9fcff"}
    GradientStop{position:1;color:w.dark?"#25282d":"#f0f5fb"}
   }}
   Surface{id:headerTexture;substrate:headerBase}
   MouseArea{anchors.fill:parent;onDoubleClicked:w.maximize();property point start;onPressed:m=>start=Qt.point(m.x,m.y);onPositionChanged:m=>{if(pressed&&Math.hypot(m.x-start.x,m.y-start.y)>4)w.startSystemMove()}}
   RowLayout{
    anchors.fill:parent;anchors.leftMargin:12;spacing:w.narrow?2:8
    Btn{width:34;Layout.preferredWidth:34;hint:"返回首页";onClicked:w.page=-1
     Image{anchors.centerIn:parent;source:"qrc:/assets/B.svg";sourceSize:Qt.size(29,29)}
    }
    T{text:"Luma Studio";bold:true;px:16;visible:w.width>=900}
    Item{width:4}
    Rule{vert:true;visible:w.width>880}
    Item{
     visible:w.page>=0
     property int stride:w.width<920?38:80
     Layout.preferredWidth:stride*3; Layout.preferredHeight:32
     Lens{
      visible:!w.legacy&&w.page>=0&&w.page<3;surface:headerTexture
      x:Math.min(2,Math.max(0,w.page))*parent.stride
      width:parent.stride-4;height:32;corner:11
      property var target:tabs.itemAt(Math.min(2,Math.max(0,w.page)))
      warmth:target?target.heat:0;pointer:target?target.direction:Qt.point(0,0);pressure:target?target.compression:0
      Behavior on x{NumberAnimation{duration:w.reduce?0:188;easing.type:Easing.OutCubic}}
     }
     Repeater{id:tabs;model:["编辑","实验","分析"]
      Btn{required property int index;required property string modelData;active:w.page===index
       objectName:"tab"+index;segment:true;surface:headerTexture;x:index*parent.stride;width:parent.stride-4
       sym:["sliders-horizontal","flask-conical","chart-no-axes-column"][index];text:w.width<920?"":modelData;hint:modelData;size:16
       onClicked:w.route(index)}
     }
    }
    Flex{}
    Btn{surface:headerTexture;objectName:sym;visible:w.page>=0;hint:"打开图片  Ctrl+O";text:w.narrow?"":"打开";sym:"folder-open";onClicked:w.openFiles()}
     Btn{surface:headerTexture;visible:w.page===0;sym:"save";hint:"保存可编辑工程";text:w.width>=1350?"工程":"";onClicked:projectMenu.popup()
     Menu{id:projectMenu
      MenuItem{text:"打开工程或图片…";onTriggered:w.openFiles()}
      MenuItem{text:"保存工程";onTriggered:w.saveProject()}
      MenuItem{text:"工程另存为…";onTriggered:w.saveProject(true)}
      MenuSeparator{}
      MenuItem{text:"保存图像  Ctrl+S";onTriggered:w.saveDoc(false)}
     }
    }
    Btn{surface:headerTexture;objectName:sym;visible:w.page===0;active:w.compare;hint:"原图对比";text:w.width>1050?"原图对比":"";sym:"columns-2";onClicked:{w.compare=!w.compare;workspace.forceActiveFocus()}}
    Btn{surface:headerTexture;objectName:sym;visible:w.page>=0;soft:true;text:w.width>=800?"导出":"";sym:"share";hint:w.page===1?"导出实验 CSV 及 PNG":"导出已提交版本";onClicked:w.exportCopy()}
    Btn{surface:headerTexture;objectName:sym;sym:"settings";hint:"设置  Ctrl+,";onClicked:w.dialog="settings"}
    Rule{vert:true}
    Row{
     Btn{sym:"minus";width:42;hint:"最小化";onClicked:w.showMinimized()}
     Btn{sym:w.expanded?"copy":"square";size:13;width:42;hint:"最大化 / 还原";onClicked:w.maximize()}
     Btn{sym:"x";width:42;danger:true;hint:"关闭";onClicked:w.close()}
    }
   }
   Row{visible:w.page>=0&&w.width>=1230;anchors.centerIn:parent;spacing:9
    Image{asynchronous:true;source:w.current<0?"":w.docs[w.current].project?w.frame("original"):w.docs[w.current].url;width:27;height:19;sourceSize.width:80;fillMode:Image.PreserveAspectCrop;clip:true}
    T{text:w.filename+(w.dirty||w.edited||layers.draft||layers.commit?"  •":"");px:12;width:Math.min(implicitWidth,155)}
   }
   Rule{anchors.bottom:parent.bottom}
  }
  DropArea{
   id:drop;anchors.fill:parent;enabled:!w.dialog&&!w.saving
   onDropped:e=>{if(e.hasUrls){for(const url of e.urls)w.add(url);e.acceptProposedAction()}}
   Rectangle{anchors.fill:parent;anchors.margins:6;visible:drop.containsDrag;color:"#331e8eff";radius:12;border.width:2;border.color:w.accent
    T{text:"松开以导入图片";anchors.centerIn:parent;px:20;bold:true}}
  }
  MaterialLab{id:materialLab;anchors.fill:parent;z:5;visible:w.dialog==="material"}
  Sheets{visible:w.dialog!=="material"&&opacity>0;anchors.fill:parent;z:4;onSave:writer.open();onReference:{w.referenceChooser=true;picker.open()}}
  Rectangle{z:6;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:56
   height:Math.max(40,toast.implicitHeight+18);width:Math.min(w.width-44,toast.implicitWidth+44);radius:20;color:w.panel;border.color:w.line
   opacity:w.notice?1:0;Behavior on opacity{NumberAnimation{duration:w.still?0:140}}
   T{id:toast;anchors.centerIn:parent;width:parent.width-36;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.Wrap;text:w.notice;bold:true}
  }
  Repeater{
   model:[Qt.LeftEdge,Qt.RightEdge,Qt.TopEdge,Qt.BottomEdge,Qt.TopEdge|Qt.LeftEdge,Qt.TopEdge|Qt.RightEdge,Qt.BottomEdge|Qt.LeftEdge,Qt.BottomEdge|Qt.RightEdge]
   MouseArea{required property int modelData;required property int index;enabled:!w.expanded
    x:modelData&Qt.RightEdge?w.width-width:0;y:modelData&Qt.BottomEdge?w.height-height:0
    width:index>=4?8:index<2?4:w.width;height:index>=4?8:index<2?w.height:4
    cursorShape:index<2?Qt.SizeHorCursor:index<4?Qt.SizeVerCursor:index===4||index===7?Qt.SizeFDiagCursor:Qt.SizeBDiagCursor
    onPressed:w.startSystemResize(modelData)
   }
  }
 }
 Rectangle{
  visible:w.saving&&!w.writingProject||w.loading>=0;anchors.centerIn:parent;radius:15;color:w.panel;border.color:w.line;width:234;height:54
  T{anchors.centerIn:parent;width:parent.width-20;horizontalAlignment:Text.AlignHCenter;text:w.writingProject?"正在保存可编辑工程…":w.saving?(w.toSaveCSV?"正在导出 CSV 和 PNG…":"正在保存全分辨率图片…"):"正在打开 "+(w.docs[w.loading]?.title||"")+"    Esc 取消"}
 }
 Review7{running:w.seven}
 Review6{running:w.stage6Test&&!w.seven}
 Review{enabled:!!captureMode&&!w.stage6Test&&!(captureMode.split(",")[2]||"").startsWith("5")}
 Review5{running:(captureMode.split(",")[2]||"").startsWith("5")}
 Component.onCompleted:{if(!captureMode){loadPrefs();showMaximized();if(Application.arguments.includes("--studio")||Application.arguments.includes("--material"))openDoc(0);if(Application.arguments.includes("--material"))dialog="material";if(startupFile.toString())add(startupFile)}}
}
