.pragma library

function snapshot(w) {
    return {key:w.op,object:w.marking?w.shape:null,overlay:w.overlay,v:w.numbers.slice(),mode:w.mode,label:w.label,color:w.mark,sx:w.sx,sy:w.sy}
}
function remember(w,view) {
    if(w.current<0)return
    w.docs[w.current].layerId=w.layerId;w.docs[w.current].mode5=w.mode5
    w.docs[w.current].state={
        full:w.full,locked:w.locked,hist:w.hist,cursor:w.cursor,saved:w.saved,dirty:w.dirty,draft:snapshot(w),
        pending:w.pending,invalid:w.invalid,edited:w.edited,live:w.live,compare:w.compare,parallel:w.parallel,
        factor:view.factor,dx:view.dx,dy:view.dy,divider:view.divider
    }
}
function restore(w,view,index,meta) {
    const d=w.docs[index],s=d.state
    w.restoring=true
    w.current=index
    w.meta=meta
    w.full=!!s?.full;w.locked=s?s.locked:true
    d.version=meta.version
    d.meta=meta
    w.sampleColor=[]
    w.hist=s?s.hist:[]
    w.cursor=s?s.cursor:0
    w.saved=s?s.saved:0
    w.dirty=s?s.dirty:false
    w.compare=s?s.compare:false
    w.parallel=s?s.parallel:false
    if(s){
        w.select(s.draft.key,false,s.draft.mode)
        w.numbers=s.draft.v
        w.shape=s.draft.object||null;w.overlay=s.draft.overlay;w.mark=s.draft.color
        w.label=s.draft.label
        w.sx=s.draft.sx
        w.sy=s.draft.sy
        w.pending=s.pending
        w.live=s.live
        w.edited=s.edited
        view.factor=s.factor
        view.dx=s.dx
        view.dy=s.dy
        view.divider=s.divider
    }else{
        w.sx=.5
        w.sy=.55
        w.select("tone",d.url.toString().endsWith("/Moraine.jpg"))
        view.fit()
        view.divider=.5
    }
    w.restoring=false
}
function id(doc){return doc.url.toString()}
function request(pipeline,doc){
    const s=doc.state
    let draft={}
    if(s&&s.live&&s.pending&&!s.invalid&&s.draft.key!=="crop")draft=s.draft
    if(!s&&id(doc).endsWith("/Moraine.jpg"))
        draft={key:"tone",v:[.35,18,-32,26,-8,12]}
    const history=s?s.hist.slice(0,s.cursor):[]
    requestPlan(pipeline,id(doc),doc.version||"",doc.url,history,draft,!!s?.full||["crop","draw","text","grow","select"].includes(s?.draft?.key))
}
// Resolve object revisions in their original position before later pixel operations.
function resolve(history){
    let list=[]
    for(const item of history){
        if(!item.object){list.push(item);continue}
        const index=list.findIndex(h=>h.object?.id===item.object.id)
        if(item.removed){if(index>=0)list.splice(index,1)}
        else if(index>=0)list[index]=item
        else list.push(item)
    }
    return list
}
function requestPlan(pipeline,id,version,url,history,draft,full){
    if(draft.object){history=history.concat([draft]);draft={}}
    pipeline.request(id,version,url,resolve(history),draft,full)
}
function mapPoint(p,from,to){
    const x=p.x-from[4],y=p.y-from[5],det=from[0]*from[3]-from[1]*from[2]
    const a=(x*from[3]-y*from[2])/det,b=(y*from[0]-x*from[1])/det
    return {x:to[0]*a+to[2]*b+to[4],y:to[1]*a+to[3]*b+to[5]}
}
function branch(w,command=snapshot(w)){
    if(w.saved>w.cursor)w.saved=-1
    w.hist=w.hist.slice(0,w.cursor).concat([command])
    w.cursor=w.hist.length
    w.dirty=true
    w.pending=false
    w.edited=false
}
