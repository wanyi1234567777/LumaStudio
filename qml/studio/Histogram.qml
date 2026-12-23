import QtQuick
Item {
 id:g
 property var dataSet:visible?w.result.bins||[]:[]
 property int channel:w.channel
 property int bucket:-1
 property bool expanded:false
 property var colors:[w.dark?"#ff6867":"#ce3547",w.dark?"#4be7a5":"#00865c",w.dark?"#5aaeff":"#126ce2",w.ink]
 property var visibleChannels:[true,true,true]
 property bool linear:false
 onDataSetChanged:graph.requestPaint()
 onColorsChanged:graph.requestPaint()
 onChannelChanged:graph.requestPaint()
 onLinearChanged:graph.requestPaint()
 onVisibleChannelsChanged:graph.requestPaint()
 Canvas{
  id:graph;anchors.fill:parent;anchors.bottomMargin:19
  onPaint:{
   const c=getContext('2d');c.reset()
   if(!g.dataSet||g.dataSet.length!==4)return
   c.strokeStyle=w.line;c.lineWidth=1
   for(let n=0;n<5;n++){c.beginPath();c.moveTo(n*width/4,0);c.lineTo(n*width/4,height);c.stroke();c.beginPath();c.moveTo(0,n*height/4);c.lineTo(width,n*height/4);c.stroke()}
   const channels=g.channel===0?[0,1,2]:[3]
   let max=1
   for(let b of channels)for(let v of g.dataSet[b])max=Math.max(v,max)
   for(let b of channels){
    if(b<3&&!g.visibleChannels[b])continue
    const ar=g.dataSet[b]
    c.beginPath();c.moveTo(0,height)
    for(let i=0;i<256;i++){
     let val=g.linear?ar[i]/max:Math.sqrt((2*ar[i]+ar[Math.max(0,i-1)]+ar[Math.min(255,i+1)])/(4*max))
     c.lineTo(i*width/255,height*(1-val*.95))
    }
    c.strokeStyle=g.colors[b];c.globalAlpha=.98;c.lineWidth=1.35;c.stroke()
    c.lineTo(width,height);c.closePath();c.fillStyle=g.colors[b];c.globalAlpha=.29;c.fill()
   }
  }
  onWidthChanged:requestPaint()
  onHeightChanged:requestPaint()
 }
 Repeater{model:[0,64,128,192,255]
  T {required property int index;required property int modelData
   text:modelData;px:11;dim:true;x:index*(g.width-width)/4;y:g.height-height}
 }
 MouseArea{anchors.fill:graph;hoverEnabled:true;onPositionChanged:m=>g.bucket=Math.max(0,Math.min(255,Math.round(m.x/width*255)));onExited:g.bucket=-1}
 Rectangle{visible:g.bucket>=0;x:g.bucket*g.width/255;width:1;height:graph.height;color:w.ink;opacity:.7}
 Rectangle{visible:g.bucket>=0 && g.dataSet.length===4;z:3;x:g.bucket>128?2:g.width-width-2;y:0;radius:7;color:w.panel;border.color:w.line;width:legend.width+18;height:legend.height+12
  T{id:legend;anchors.centerIn:parent;px:11;text:parent.visible?"灰阶 "+g.bucket+"\n"+(g.channel?"Y  "+g.dataSet[3][g.bucket]:[0,1,2].map(i=>"RGB"[i]+"  "+g.dataSet[i][g.bucket]).join("\n")):""}
 }
}
