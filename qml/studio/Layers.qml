import QtQuick
import QtQuick.Dialogs
import "Placement.js" as Place
import "Session.js" as Session
Item{
 id:controller
 property string mode:"rect"
 property string active:"base"
 property var draft:null
 property var commit:null
 property int cancelSerial:0
 property var queue:[]
 property var undone:[]
 property int pendingCount:queue.length+(commit?1:0)
 property int proofMode:4
 property bool before:false
 property int brushMode:0
 property var redoInk:[]
 property string resumeMode:"move"
 readonly property bool refining:draft?.action==="refine"||draft?.action==="isolate"
 readonly property bool backdrop:draft?.action==="background"
 property bool fitBackground:false
 function startRefine(){
  if(readOnly||w.busy||draft)return
  if(w.cursor>=64){w.say("历史已满，请先撤销或另存");return}
  if(current.locked||!current.shown){w.say("请先显示并解锁当前层");return}
  const cut=mode==="fix"
  if(!cut&&!current.enabled){w.say("请先恢复蒙版再修边");return}
  if(cut&&(area<=0||report.cut!==active)){w.say("请先在当前层框选");return}
  if(!cut&&!current.mask){w.say("请先从选区建立蒙版");return}
  resumeMode=mode;mode="fine";maskView=false;w.compare=false
  proofMode=4;before=false;brushMode=0;minus=false;redoInk=[]
  diameter=8;hardness=85;strength=100
  draft=command(cut?"isolate":"refine",{shift:0,smooth:0,feather:cut?1:0,guide:0,strokes:[]})
  w.update()
 }
 function propose(changes){
  if(!draft||painting)return
  draft=Object.assign({},draft,changes);w.update()
 }
 function viewProof(n){
  if(!refining||painting)return
  let old=proofMode;proofMode=n
  if([3,4,5].includes(old)&&[3,4,5].includes(n))return
  w.update()
 }
 function addInk(c){
  if(!refining)return
  redoInk=[]
  propose({strokes:draft.strokes.concat([c])})
 }
 function background(url){
  if(draft||readOnly)return
  fitBackground=false
  draft=command("background",{file:url.toString(),fitImage:false})
  w.update()
 }
 property bool autoPick:false
 property var bounds:[]
 property var originals:({})
 property var grab:null
 property var guides:[null,null]
 readonly property var placement:draft?.action==="place"?draft:commit?.action==="place"?commit:null
 function movable(){
  if(current.locked||!current.shown||current.draw===false){w.say("请先显示并解锁当前层");return false}
  if(rows.some(r=>r.owner===active&&r.locked)){w.say("先解锁关联补丁，避免移动错位");return false}
  return true
 }
 function startPlace(){
  if(readOnly||w.busy||!movable())return
  if(w.cursor>=64){w.say("历史已满，请先撤销或另存");return}
  if(draft){w.guardLayer(()=>startPlace());return}
  const b=pipeline.corners(active)
  if(!b.length){w.say("当前层没有可见内容");return}
  bounds=b
  let m={}
  for(let r of rows)m[r.id]=r.matrix
  originals=m
  maskView=false;mode="move"
  draft=command("place",{cx:(b[0]+b[4])/2,cy:(b[1]+b[5])/2,dx:0,dy:0,scale:100,angle:0})
  workspace.forceActiveFocus()
 }
 function setPlace(name,value){
  if(!draft||!placement||painting)return
  let next=Object.assign({},draft);next[name]=value;draft=next
  w.update()
 }
 function startHandle(x,y,unit){
  if(!draft||commit||w.loading>=0)return
  if(w.busy){w.say("等精算完成后可继续拖动");return}
  grab=Place.press(draft,bounds,unit,x,y)
  if(grab){workspace.forceActiveFocus();painting=true;driver.log("handle",grab.kind)}
 }
 function handle(x,y,mods,unit,done){
  if(!grab)return
  const result=Place.drag(grab,x,y,!!(mods&Qt.ShiftModifier),!(mods&Qt.ControlModifier),unit,w.iw,w.ih)
  draft=result.draft;guides=result.guides
  moving=!!report.planes&&rows.length>0
  if(done){grab=null;painting=false;guides=[null,null];w.update()}
  else if(!moving&&!timer.running)timer.start()
 }
 function planeMap(row){
  const m=originals[row.id]||row.matrix||[1,0,0,1,0,0]
  return placement?Place.matrix(placement,m):row.matrix
 }
 property int mx:0
 property int my:0
 property bool moving:false
 property bool maskView:false
 readonly property var focusLayer:rows.find(r=>r.id===(draft?.target||commit?.target||active))||current
 readonly property bool fixing:["remove","stamp","heal"].includes(mode)
 readonly property bool cutting:["cut","fix"].includes(mode)
 readonly property string stateLabel:commit?(commit.action==="cut"?"正在分离前景":commit.action==="fix"?"正在修正边缘":fixing?"正在计算补丁":"正在应用"+commit.title):""
 readonly property var settingsKeys:["sourceX","sourceY","combine","scope","displayMode","diameter","minus","feather","hardness","strength","brushColor","local","radius","ns","effect","amount","iterations","grow","smooth","tolerance","maskView"]
 function rememberTools(doc){
  const settings={}
  for(const name of settingsKeys)settings[name]=controller[name]
  doc.tools=settings
 }
 property var defaults:({})
 Component.onCompleted:{for(const name of settingsKeys)defaults[name]=controller[name]}
 function restoreTools(doc){
  for(const name of settingsKeys)controller[name]=(doc.tools||defaults)[name]
  sampling=false
  active=doc.layerId||"base";mode=doc.mode5||"rect"
 }
 function editMask(id){
  if(readOnly)return
  if(draft){w.guardLayer(()=>editMask(id));return}
  pick(id);enter("maskStroke");maskView=true
 }
 function quick(effectName,region){
  effect=effectName;scope=region;localPreview()
 }
 property bool readOnly:!!commit||painting
 property bool canQueue:!commit||(!!commit.path&&freehand&&mode===commit.action)
 function canBegin(){
  if(refining){
   if(draft.strokes.length>=64){w.say("已到 64 笔，应用后可继续");return false}
   return !commit
  }
  if(!canQueue||w.loading>=0||w.saving&&!w.writingProject||draft){w.say("请先完成当前操作");return false}
  if(w.cursor+pendingCount>=64||pendingCount>=32){w.say("队列或历史已满，请等候或撤销后继续");return false}
  if(pendingCount>=28||w.cursor+pendingCount>=60)w.say("还可接受 "+Math.min(32-pendingCount,64-w.cursor-pendingCount)+" 笔")
  return true
 }
 function beginStroke(){
  let target=active
  if(mode==="paint"&&current.role!=="paint"&&commit?.action==="paint")target=commit.uid
  return command(mode,{restore:refining&&brushMode===2,exactRadius:true,target:target,local:local,ns:ns,radius:radius,sourceX:sourceX,sourceY:sourceY,
   grow:grow,smooth:smooth,iterations:iterations,diameter:diameter,hardness:hardness,strength:strength,
   minus:minus,combine:combine,color:brushColor})
 }
 function accept(c,redo=false){
  if(!redo)undone=[]
  driver.log("accept",pendingCount,c.uid)
  if(commit){queue=queue.concat([c]);return}
  draft=null;commit=c;w.pending=false;w.edited=false;w.update()
 }
 function undoLast(){
  if(painting){cancelGesture();return}
  if(refining){
   if(draft.strokes.length){redoInk=[draft.strokes[draft.strokes.length-1]].concat(redoInk);propose({strokes:draft.strokes.slice(0,-1)})}
   else w.say("没有可撤销的修边笔画")
   return
  }
  if(!commit){w.jump(w.cursor-1);return}
  const last=queue.length?queue[queue.length-1]:commit
  undone=[last].concat(undone);driver.log("undoPending",pendingCount,last.uid)
  if(queue.length)queue=queue.slice(0,-1)
  else{commit=null;moving=false;pipeline.cancel();w.busy=false;w.update()}
 }
 function redoLast(){
  if(painting)return
  if(refining){
   if(redoInk.length){propose({strokes:draft.strokes.concat([redoInk[0]])});redoInk=redoInk.slice(1)}
   return
  }
  if(!undone.length){if(!commit)w.jump(w.cursor+1);return}
  let c=undone[0];undone=undone.slice(1);accept(c,true)
 }
 function cancelGesture(){
  if(grab){draft=grab.start;grab=null;guides=[null,null];painting=false;moving=false;cancelSerial++;w.update();return}
  painting=false;moving=false;cancelSerial++
  if(draft?.action==="move"){draft=null;pipeline.cancel();w.busy=false;w.update()}
 }
 function nudge(x,y){if(placement&&!readOnly){setPlace(x?"dx":"dy",x?placement.dx+x:placement.dy+y);return}if(mode==="move"&&!readOnly&&!draft)act("move",{dx:x,dy:y})}
 function adjustSize(delta){diameter=Math.max(1,Math.min(500,diameter+delta))}
 function slide(x,y){
  mx=x;my=y
  if(report.planes&&rows.length)moving=true
  else preview("move",{dx:x,dy:y})
 }

 readonly property bool picking:files.visible
 property string fileAction:""
 readonly property var report:w.result.report||({})
 property var rows:[]
 function setRows(report){
  const next=report.layers||[]
  if(JSON.stringify(next)!==JSON.stringify(rows))rows=next
 }
 readonly property int area:report.area??-1
 readonly property var current:rows.find(r=>r.id===active)||({id:"base",name:"照片",alpha:100,shown:true,pos:1,key:"result"})
 readonly property var rectangle:{
  const last=w.hist[w.cursor-1]
  return area>=0&&mode==="rect"&&last?.action==="rect"&&!last.combine?last.box:null
 }
 property var dimensions:[0,0,1,1]
 onRectangleChanged:if(rectangle)dimensions=rectangle.slice()
 function sizeAt(i,n){
  const a=dimensions.slice();a[i]=n
  a[2]=Math.min(w.iw-a[0],a[2]);a[3]=Math.min(w.ih-a[1],a[3]);dimensions=a
 }
 
 function abort(){if(mode==="fine")mode=resumeMode;before=false;redoInk=[];grab=null;guides=[null,null];queue=[];undone=[];moving=false;commit=null;draft=null;cancelSerial++}
 function resetDraft(){draft=null;cancelSerial++}
 function cancelLayer(){
  if(painting){const place=!!grab;cancelGesture();if(!place)return true}
  if(commit||draft){const count=pendingCount;abort();if(count)w.say("已取消 "+count+" 项操作，后台计算可能仍在结束");pipeline.cancel();w.busy=false;w.update();return true}
  if(w.op==="select"&&area>=0){act("clear");return true}
  return false
 }
 property bool painting:false
 property int feather:1
 property int grow:0
 property int smooth:0
 property int iterations:3
 property int amount:75
 property string effect:"bright"
 property int scope:0
 property int warmth:35
 property int sat:15
 property int contrast:0
 property int radiusLocal:10
 function localPreview(){
  let target=active
  if(scope>=2){
   const candidates=rows.filter(r=>r.shown&&(scope===2?r.role==="subject":r.role==="newbg"||r.role==="back"))
   const match=candidates.length===1?candidates[0]:candidates.find(r=>r.id===active)
   if(candidates.length>1&&!match){resetDraft();w.update();w.say("有多个候选，请在图层中选定一个后重试");return}
   if(!match){resetDraft();w.update();w.say("请先分离主体，并显示要调整的图层");return}
   target=match.id
  }
  if(scope===1&&area<=0){w.say("请先建立非空选区");return}
  preview("local",{target:target,kind:effect,amount:amount,scope:["layer","selection","subject","background"][scope],radius:effect==="blur"?radiusLocal:2,temp:effect==="warm"?warmth:0,sat:effect==="warm"?sat:0,contrast:contrast})
 }
 property bool local:false
 property bool ns:false
 property int radius:3
 property int sourceX:-1
 property int sourceY:-1
 property bool sampling:false
 property int diameter:32
 property int hardness:85
 property int strength:100
 property bool minus:false
 property int combine:0
 property int tolerance:24
 property bool eight:true
 property bool allColors:false
 property int displayMode:0
 property string brushColor:"#ffd452"
 readonly property bool freehand:["fine","remove","stamp","heal","fix","lasso","brush","maskStroke","paint","erase"].includes(mode)
 function enter(tool){
  if(readOnly){w.say("请先完成当前操作");return}
  if(draft&&(!captureMode||w.stage6Test)){w.guardLayer(()=>enter(tool));return}
  maskView=false
  w.inspector=true;mode=tool;if(tool==="cut"||tool==="remove")displayMode=0
  if(w.op!=="select")w.choose("select")
  else if(draft){resetDraft();w.update()}
 }
 function pick(id){
  if(readOnly){w.say("请先完成当前操作");return}
  if(draft&&(!captureMode||w.stage6Test)){w.guardLayer(()=>pick(id));return}
  maskView=false
  if(draft){resetDraft();w.update()}
  active=id
 }
 function delivered(){
  if(placement&&!grab)moving=false
  if(commit){const activeBefore=active;const keepActive=commit.action==="order";moving=false;driver.log("committed",w.cursor+1,commit.uid);if(commit.action==="cut"){mode="fix";minus=false;diameter=12}if(["split","keep","isolate","background"].includes(commit.action))mode="move";if(commit.action==="refine")mode="maskStroke";driver.log("branch");Session.branch(w,commit);driver.log("branched");commit=null;driver.log("cleared");active=keepActive?activeBefore:report.active||"base"}
  if(!rows.some(r=>r.id===active))active=report.active||"base"
  if(!current.mask)maskView=false
  if(queue.length){
   commit=queue[0];queue=queue.slice(1);w.busy=true
   Qt.callLater(function(){if(commit)w.update()})
  }
 }
 property var titles:({isolate:"精修并保留主体",refine:"精细修边",place:"画布变换",fit:"适应画布",fill:"填充画布",local:"局部调整",remove:"消除笔",stamp:"仿制图章",heal:"修复画笔",cut:"智能抠图",fix:"笔画修正",edge:"优化边缘",lasso:"套索",wand:"魔棒",brush:"涂选",paint:"涂鸦",erase:"橡皮擦",invert:"反选",morph:"整理选区",all:"全选",load:"载入蒙版",importMask:"导入蒙版",makeMask:"建立蒙版",threshold:"分割选区",disable:"切换蒙版",negative:"反相蒙版",removeMask:"移除蒙版",maskStroke:"修边",rect:"矩形选区",clear:"取消选区",split:"分离主体与背景",keep:"保留主体",copy:"复制选区",empty:"新建透明层",import:"添加图片",duplicate:"复制图层",rename:"重命名",show:"图层显隐",lock:"锁定",order:"排列图层",delete:"删除图层",move:"移动图层",transform:"图层变换",solid:"更换底色",background:"图片背景"})
 function command(action,options){
  return Object.assign({key:"layer",action:action,title:titles[action]||action,target:active,uid:pipeline.uid()},options||{})
 }
 function act(action,options){
  if(readOnly||w.loading>=0||w.saving&&!w.writingProject){w.say("正在处理，请稍候");return}
  if(w.cursor>=64){w.say("已达 64 步，请先保存工程");return}
  if(draft&&draft.action!=="move"&&options!==draft&&(!captureMode||w.stage6Test)){w.guardLayer(()=>act(action,options));return}
  if(["move","place","transform"].includes(action)&&!movable())return
  accept(command(action,options))
 }
 function preview(action,options){if(!commit&&(!painting||action==="move")){draft=command(action,options);if(!timer.running)timer.start()}}
 function applyDraft(){if(draft&&!painting)act(draft.action,draft)}
 function file(action){
  if(draft){w.guardLayer(()=>file(action));return}
  if(readOnly)return
  fileAction=action;files.open()
 }
 function exportOne(url){
  if(draft||readOnly){w.say("请先应用或取消预览");return}
  if(!rows.length||w.busy||w.saving)return
  if(current.role==="subject"&&!current.shown){w.say("请先显示主体");return}
  if(w.docs.some(d=>d.url.toString().toLowerCase()===url.toString().toLowerCase()||d.target&&d.target.toString().toLowerCase()===url.toString().toLowerCase())){w.say("请保留原图");return}
  w.exporting=true;w.closeAfter=false;w.saving=true;w.toSaveCSV=false
  pipeline.write(w.docs[w.current].url,w.docs[w.current].version,Session.resolve(w.hist.slice(0,w.cursor)),url,current.role==="subject"?"group:"+active:active)
 }
 FileDialog{id:files;fileMode:controller.fileAction==="png"?FileDialog.SaveFile:FileDialog.OpenFile
  defaultSuffix:controller.fileAction==="png"?"png":""
  nameFilters:controller.fileAction==="png"?[controller.current.role==="subject"?"透明主体及可见关联补丁 PNG (*.png)":"仅当前层 PNG (*.png)"]:["图片 (*.png *.jpg *.jpeg *.bmp)"]
  onAccepted:if(controller.fileAction==="png")controller.exportOne(selectedFile);else if(controller.fileAction==="background")controller.background(selectedFile);else controller.act(controller.fileAction,{file:selectedFile.toString()})
 }
}
