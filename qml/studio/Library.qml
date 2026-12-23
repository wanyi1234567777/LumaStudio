import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tools.js" as D
Rectangle{
 id:book;color:w.base
 property var pageData:D.pages[w.helpIndex]
 Rectangle{
  id:groupsPane;width:Math.min(parent.width*.3,266);height:parent.height;color:w.panel
  Column{
   width:parent.width-36;x:18;y:20;spacing:10
   RowBar{
    Btn{sym:"chevron-left";onClicked:w.route(0);hint:"返回编辑"}
    T{text:"算法知识库";bold:true;px:16}
   }
   TextField{id:find;width:parent.width;height:36;placeholderText:"搜索算法";placeholderTextColor:w.muted;color:w.ink;leftPadding:12;background:Rectangle{color:w.field;radius:9;border.color:w.line}}
   Repeater{model:D.pages
    Column{required property var modelData;required property int index;width:parent.width;spacing:6
     visible:!find.text||modelData.join(" ").toLowerCase().includes(find.text.toLowerCase())
     T{text:modelData[1];dim:true;px:12;visible:find.text||!index||D.pages[index-1][1]!==text;topPadding:12}
     Btn{text:modelData[2];active:w.helpIndex===index;width:parent.width;onClicked:w.helpIndex=index}
    }
   }
   T{text:"没有匹配的算法";visible:!D.pages.some(p=>p.join(" ").toLowerCase().includes(find.text.toLowerCase()));dim:true}
  }
 }
 Flickable{
  anchors.left:groupsPane.right;anchors.right:parent.right;height:parent.height;clip:true;contentHeight:article.height+80;boundsBehavior:Flickable.StopAtBounds
  ScrollBar.vertical:ScrollBar{}
  Column{
   id:article;width:Math.min(parent.width-64,880);anchors.horizontalCenter:parent.horizontalCenter;y:32;spacing:18
   RowBar{
    T{text:book.pageData[2];bold:true;px:23}
    Flex{}
    Btn{text:"打开工具";sym:"arrow-up-right";filled:true;onClicked:{w.route(0);w.inspector=true;w.choose(book.pageData[0])}}
   }
   T{text:book.pageData[3];width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;px:15}
   Row{
    width:parent.width;spacing:16
    Repeater{model:["original","study"]
     Column{required property string modelData;required property int index;width:(parent.width-16)/2;spacing:7
      Image{source:w.page===3&&(index===0||w.studyAvailable)?w.frame(modelData):"";cache:false;width:parent.width;height:Math.min(book.height*.31,width*.61);fillMode:Image.PreserveAspectCrop;clip:true}
      T{text:index?"示例输出 · 最长边 720 px":"输入图像";dim:true;px:12}
     }
    }
   }
   T{text:"计算原理";bold:true;px:16}
   T{text:book.pageData[4];font.family:"Cambria Math";px:20;color:w.accent;width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone}
   T{text:"参数与适用场景";bold:true;px:16}
   T{text:D.tips[book.pageData[0]]+"  "+book.pageData[5];width:parent.width;wrapMode:Text.Wrap;elide:Text.ElideNone;lineHeight:1.4}
   Rectangle{width:parent.width;height:72;color:w.panel;radius:10
    T{x:18;y:12;text:"C++  /  OpenCV";dim:true;px:11}
    T{x:18;y:35;text:book.pageData[6];color:w.accent;font.family:"Consolas";width:parent.width-36;wrapMode:Text.WrapAnywhere;elide:Text.ElideNone}
   }
  }
 }
}
