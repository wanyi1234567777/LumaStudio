.pragma library
function map(d,x,y) {
    let a=d.angle*Math.PI/180, c=Math.cos(a)*d.scale/100, s=Math.sin(a)*d.scale/100
    return [d.cx+d.dx+c*(x-d.cx)-s*(y-d.cy), d.cy+d.dy+s*(x-d.cx)+c*(y-d.cy)]
}
function matrix(d,m) {
    const p=map(d,m[4],m[5]),a=d.angle*Math.PI/180,c=Math.cos(a)*d.scale/100,s=Math.sin(a)*d.scale/100
    return [c*m[0]-s*m[1],s*m[0]+c*m[1],c*m[2]-s*m[3],s*m[2]+c*m[3],p[0],p[1]]
}
function frame(d,b,unit) {
    if(!d||b.length!==8)return []
    let p=[]
    for(let i=0;i<8;i+=2)p.push(map(d,b[i],b[i+1]))
    const x=(p[0][0]+p[1][0])/2,y=(p[0][1]+p[1][1])/2
    const u=x-d.cx-d.dx,v=y-d.cy-d.dy,k=30/(unit*Math.max(.000001,Math.hypot(u,v)))
    p.push([x+u*k,y+v*k])
    return p
}
function press(d,b,unit,x,y) {
    const p=frame(d,b,unit)
    if(!p.length)return null
    let hit=-1,dist=12/unit
    for(let i=0;i<5;i++){
        let r=Math.hypot(x-p[i][0],y-p[i][1])
        if(r<dist){hit=i;dist=r}
    }
    if(hit<0){
        let signs=0
        for(let i=0;i<4;i++){
            const a=p[i],q=p[(i+1)%4]
            signs+=Math.sign((x-a[0])*(q[1]-a[1])-(y-a[1])*(q[0]-a[0]))
        }
        if(Math.abs(signs)<4)return null
    }
    return {start:d,kind:hit,p:p,x:x,y:y}
}
function drag(g,x,y,shift,snap,unit,width,height){
    let d=Object.assign({},g.start),i=g.kind,dx=x-g.x,dy=y-g.y
    let cx=d.cx+d.dx,cy=d.cy+d.dy,guides=[null,null]
    if(i===4){
        let angle=d.angle+(Math.atan2(y-cy,x-cx)-Math.atan2(g.y-cy,g.x-cx))*180/Math.PI
        if(shift)angle=Math.round(angle/15)*15
        d.angle=((angle+540)%360+360)%360-180
    }else if(i>=0){
        let a=g.p[(i+2)%4],v=g.p[i],u=v[0]-a[0],w=v[1]-a[1]
        const edge=j=>Math.hypot(g.p[j][0]-g.p[0][0],g.p[j][1]-g.p[0][1])
        const floor=Math.min(1,1/Math.max(.00001,Math.min(edge(1),edge(3))))
        let k=Math.min(1000/d.scale,Math.max(.01/d.scale,floor,1+(dx*u+dy*w)/(u*u+w*w)))
        d.scale=Math.min(1000,Math.max(.01,d.scale*k))
        d.dx+=(cx-a[0])*(k-1);d.dy+=(cy-a[1])*(k-1)
    }else{
        function align(axis,delta,size){
            if(!snap)return delta
            const q=g.p.slice(0,4).map(t=>t[axis]+delta)
            let lo=Math.min(...q),hi=Math.max(...q),best=6/unit,offset=0
            for(const pair of [[lo,0],[(lo+hi)/2,size/2],[hi,size]]){
                const t=pair[1]-pair[0]
                if(Math.abs(t)<best){best=Math.abs(t);offset=t;guides[axis]=pair[1]}
            }
            return delta+offset
        }
        d.dx+=align(0,dx,width);d.dy+=align(1,dy,height)
    }
    return {draft:d,guides:guides}
}
