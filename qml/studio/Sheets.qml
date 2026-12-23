import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
Item{
 id:shell
 signal save()
 signal reference()
 property string key:""
 property int tab:1
 property bool settings:key==="settings"
 property bool wide:width>=800
 property var groups:["通用","外观","性能","快捷键","文件保存","关于"]
 property var icons:["settings","sun","cpu","keyboard","folder","info"]
 property var descriptions:({
  "exportLayer":[layers.current.role==="subject"?"透明主体 PNG":"单层 PNG",w.iw+" × "+w.ih+"  ·  原画布尺寸，保留透明度\n"+(layers.current.role==="subject"?"仅此可见主体和可见关联补丁。排除背景、其他主体及独立补丁。":"仅导出当前层本身，含蒙版和不透明度。忽略隐藏状态，不含其他层。"),"选择位置"],
  "export":["可见合成 PNG",w.iw+" × "+w.ih+"  ·  8 位，保留透明度\n按层序合成可见图层与补丁。仅导出已应用版本，排除检查底。","选择位置"],
  "saveDraft":["应用当前草稿并保存？","保存后保留原文件。选择取消可继续调整参数。","应用并保存"],
  "draft":["切换工具前放弃草稿？","选择取消可返回并应用当前修改。","放弃并切换"],
  "clear":["清除历史记录？","这会撤销当前文档的所有处理并恢复原图。","恢复原图"],
  "quit":["保存修改？",w.filename+(w.hasProject?" 有未保存的工程修改。未应用的草稿请先确认或取消。":" 有未保存的修改。保存时将应用已编辑的草稿。"),w.hasProject?"保存工程":"保存"],
  "layerDraft":["保留图层预览？","应用后继续，或放弃这次预览。取消可返回调整。","应用并继续"],
  "applyFirst":["保存前应用修改？","应用并保存，或放弃本次草稿。取消可继续编辑。","应用并保存"],
  "writeError":["保存失败",w.failure+"。修改仍在当前文档中，请检查目标目录后重新保存。","返回文档"],
  "editError":["操作未完成",w.failure,"返回编辑"],
  "error":["无法完成操作",w.failure,"重新打开"],
  "keys":["键盘快捷键","","完成"],
  "about":["关于 Luma Studio","Luma Studio   " + Qt.application.version + "\n照片编辑、图层合成与图像处理实验。\n本地离线处理，无需上传照片。\n© 2026 wanyi1234567777   ·   MIT License","完成"]
 })
 readonly property var copy:descriptions[key]||["","",""]
 visible:opacity>0;opacity:w.dialog?1:0;enabled:!!w.dialog
 Behavior on opacity{NumberAnimation{duration:w.still?0:160;easing.type:Easing.OutCubic}}
 Connections{target:w;function onDialogChanged(){if(w.dialog&&w.dialog!=="material"){shell.key=w.dialog;sheet.forceActiveFocus();shell.tab=1}else workspace.forceActiveFocus()}}
 Rectangle{anchors.fill:parent;color:"#79050a11";MouseArea{anchors.fill:parent;onClicked:if(shell.key!=="quit")w.dismiss()}}
 Rectangle{
  id:sheet;anchors.centerIn:parent
  width:Math.min(parent.width-44,shell.settings?770:468);height:Math.min(parent.height-32,shell.settings?484:shell.key==="about"?450:shell.key==="keys"?386:shell.key==="export"?316:230)
  radius:21;color:w.panel;border.color:w.line;clip:true
  scale:w.still||w.dialog?1:.97;Behavior on scale{NumberAnimation{duration:185;easing.type:Easing.OutCubic}}
  MouseArea{anchors.fill:parent}
  RowBar{
   id:head;anchors.top:parent.top;anchors.topMargin:14;x:22;width:parent.width-42
   T{text:shell.settings?"设置":shell.copy[0];px:18;bold:true}
   Flex{}
   Btn{sym:"x";hint:"关闭";onClicked:w.dismiss()}
  }
  Rule{y:61}
  Column{
   id:sidebar;visible:shell.settings;x:16;y:76;spacing:5
   Repeater{model:shell.groups
    Btn{required property int index;required property string modelData;sym:shell.icons[index];text:modelData;width:shell.wide?151:118;height:38;active:index===shell.tab;onClicked:shell.tab=index}
   }
  }
  Flickable{
   anchors.left:parent.left;anchors.leftMargin:shell.settings?(shell.wide?200:153):24;anchors.right:parent.right;anchors.rightMargin:24
   anchors.top:parent.top;anchors.topMargin:80;anchors.bottom:parent.bottom;anchors.bottomMargin:shell.settings?18:66;clip:true
   contentHeight:body.height;boundsBehavior:Flickable.StopAtBounds;ScrollBar.vertical:ScrollBar{}
   Column{
    id:body;width:parent.width;spacing:15
    T{visible:shell.settings;text:shell.groups[shell.tab];bold:true;px:16}
    Column{
     visible:shell.settings&&shell.tab===1;width:parent.width;spacing:14
     Row{
      width:parent.width;spacing:12
      Repeater{model:["深色","浅色","跟随系统"]
       Column{
        required property int index;required property string modelData
        width:(parent.width-24)/3;spacing:7
        Rectangle{
         width:parent.width;height:81;radius:11;color:index===1?"#e9eff5":"#17191e";clip:true
         Image{source:w.asset("Moraine.jpg");sourceSize.width:260;anchors.fill:parent;anchors.margins:10;anchors.rightMargin:34;fillMode:Image.PreserveAspectCrop;clip:true}
         Rectangle{anchors.right:parent.right;anchors.rightMargin:6;y:9;width:23;height:parent.height-18;radius:4;color:index===0?"#414750":"#ffffff"}
         Rectangle{anchors.fill:parent;radius:11;color:"transparent";border.color:w.theme===index?w.accent:w.line;border.width:2}
         MouseArea{anchors.fill:parent;onClicked:w.theme=index}
        }
        T{text:modelData;anchors.horizontalCenter:parent.horizontalCenter;px:12;color:w.theme===index?w.accent:w.muted}
       }
      }
     }
     Btn{visible:!!captureMode;soft:true;text:"镜面玻璃试验台   F9";onClicked:w.dialog="material"}
     Rule{}
     Param{spec:["液态玻璃强度",0,100,1,75];amount:w.glass;onEdit:n=>w.glass=n;enabled:!w.transparency}
     RowBar{height:34;T{text:"降低透明度"}Flex{}Toggle{checked:w.transparency;onClicked:w.transparency=checked}}
     RowBar{height:34;T{text:"减少动态效果"}Flex{}Toggle{checked:w.reduce;onClicked:w.reduce=checked}}
     T{text:"深浅主题沿用同一套工具位置。降低透明度后关闭背景采样。";dim:true;px:12;width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone}
    }
    Image{visible:shell.key==="export"&&!w.pending;width:parent.width;height:104;source:visible?w.frame("result"):"";fillMode:Image.PreserveAspectFit}
    Flow{
     visible:shell.key==="about"||shell.settings&&shell.tab===5
     width:parent.width;spacing:6
     Repeater{
      model:[["官网","https://wanyi1234567777.github.io/LumaStudio/"],["GitHub","https://github.com/wanyi1234567777/LumaStudio"],["问题反馈","https://github.com/wanyi1234567777/LumaStudio/issues"],["MIT License","https://github.com/wanyi1234567777/LumaStudio/blob/main/LICENSE"],["第三方许可",appFolder+"licenses/"]]
      Btn{required property var modelData;text:modelData[0];px:12;soft:true;onClicked:Qt.openUrlExternally(modelData[1])}
     }
    }
    Image{visible:shell.key==="about"||shell.settings&&shell.tab===5;source:"qrc:/assets/B.svg";sourceSize.width:62}
    T{
     visible:!shell.settings&&shell.key!=="keys"||shell.settings&&![1,3].includes(shell.tab)
     text:!shell.settings?shell.copy[1]:["启动页　欢迎首页\n界面语言　简体中文\n\n拖放图片或按 Ctrl+O 导入，单击左上角标志回到首页。外观和最近打开路径保存在本机。","","GPU 加速　Qt Quick 自动选择渲染后端\n调色代理最长边 1800 px，课程操作自动全尺寸\n历史缓冲　每张最多 64 步\n\n预览按需更新。可在外观中关闭玻璃采样。","","格式　PNG · 8 位 RGB\n位置　首次保存时选择，另存可更换\n\n源图只读。保存不带元数据，导出副本仅包含已应用步骤。",shell.descriptions.about[1]][shell.tab]
     width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;lineHeight:1.6;dim:true
    }
    Column{
     width:parent.width;visible:shell.key==="keys"||shell.settings&&shell.tab===3
     Repeater{model:[["打开图片","Ctrl + O"],["切换图像","Ctrl + Tab"],["临时查看原图","按住 \\"],["平移画布","空格 + 拖动"],["适应窗口 / 原大","Ctrl + 0 / 1"],["撤销 / 重做","Ctrl + Z / Y"],["切换面板","F6"],["保存 / 另存","Ctrl + S / Ctrl + Shift + S"],["关闭文档","Ctrl + W"],["切换并排对比","F7"],["设置","Ctrl + ,"],["导出副本","Ctrl + E"]]
      RowBar{required property var modelData;height:29;T{text:modelData[0]}Flex{}T{text:modelData[1];color:w.accent}}
     }
    }
   }
  }
  RowBar{
   visible:!shell.settings;x:22;width:parent.width-44;anchors.bottom:parent.bottom;anchors.bottomMargin:18
   Flex{}
   Btn{visible:["layerDraft","applyFirst"].includes(shell.key);text:"放弃预览";onClicked:if(shell.key==="layerDraft")w.continueEdit(false);else{w.dialog="";w.cancelDraft()}}
   Btn{visible:shell.key==="quit";text:"放弃";onClicked:w.removeCurrent()}
   Btn{text:"取消";visible:!["keys","about"].includes(shell.key);soft:true;onClicked:w.dismiss()}
   Btn{text:shell.copy[2];filled:true;onClicked:{
     w.dialog=""
     if(shell.key==="layerDraft")w.continueEdit(true)
     else if(shell.key==="applyFirst")w.apply()
     else if(shell.key==="exportLayer")layers.file("png")
     else if(shell.key==="export")shell.save()
     else if(shell.key==="error")w.openFiles()
     else if(shell.key==="quit")w.saveDoc(false,true)
     else if(shell.key==="saveDraft"){if(w.invalid||w.cursor>=64||w.op==="hough"&&!w.overlay){w.say("请先处理当前参数");return}w.apply();w.saveDoc(w.nextTool[0])}
     else if(shell.key==="draft")w.select(...w.nextTool)
     else if(shell.key==="clear"){w.jump(0);w.hist=[];w.cursor=0;w.saved=w.saved===0?0:-1;w.dirty=w.saved!==0;w.say("原图已恢复")}
   }}
  }
 }
}
