import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

Rectangle {
    id: labView
    color:"#99070b10"
    property int material:1
    property real offset:0
    MouseArea{anchors.fill:parent;onClicked:w.dialog=""}
    Rectangle{
        width:Math.min(parent.width-32,630);height:Math.min(parent.height-22,562)
        anchors.centerIn:parent;radius:19;color:w.panel;border.color:w.line
        MouseArea{anchors.fill:parent}
        RowLayout{
            anchors{top:parent.top;left:parent.left;right:parent.right;margins:16}
            T{text:"镜面玻璃";bold:true;px:18}
            T{text:w.legacy?"原版":w.flat?"实色":"实时折射";dim:true}
            Flex{}
            Btn{text:"恢复";onClicked:{w.glass=75;w.rim=.9;w.lift=1.6;w.bevel=3.5;w.bend=2.4;w.legacy=false;w.transparency=false;w.reduce=false;labView.offset=0}}
            Btn{sym:"x";hint:"关闭";onClicked:w.dialog=""}
        }
        Flickable{
            anchors.fill:parent;anchors.margins:20;anchors.topMargin:62;clip:true
            contentWidth:width;contentHeight:body.height;boundsBehavior:Flickable.StopAtBounds
            ScrollBar.vertical:ScrollBar{}
            Column{
                id:body;width:parent.width;spacing:7
                RowBar{
                    Repeater{model:["石墨","细线","雪山","湖面"]
                        Btn{required property int index;required property string modelData;text:modelData;active:labView.material===index;onClicked:labView.material=index}
                    }
                    Flex{}
                    Btn{text:w.legacy?"新版  F8":"原版  F8";soft:true;onClicked:w.legacy=!w.legacy}
                }
                Item{
                    width:parent.width;height:130;clip:true
                    Rectangle{
                        id:sample;anchors.fill:parent;color:"#282b30";clip:true
                        Row{
                            visible:labView.material===1;x:labView.offset%14-90;y:-70;rotation:22;spacing:12
                            Repeater{model:60;Rectangle{width:2;height:270;color:"#8293ab"}}
                        }
                        Image{anchors.fill:parent;visible:labView.material>=2;source:w.asset("Moraine.jpg");sourceSize.width:1280
                            fillMode:Image.PreserveAspectCrop;verticalAlignment:labView.material===2?Image.AlignTop:Image.AlignBottom}
                    }
                    Surface{id:texture;substrate:sample}
                    Row{
                        anchors.centerIn:parent;spacing:20
                        Btn{sym:"folder-open";hint:"打开";glassKind:2;fg:"white";surface:texture;onClicked:labView.material=(labView.material+1)%4}
                        Btn{glassKind:labView.material>=2?2:0;width:110;text:"取消";surface:texture;soft:true;fg:"white";onClicked:labView.offset=0}
                        Btn{objectName:"testBlue";width:128;text:"应用";surface:texture;filled:true;onClicked:w.say("已应用当前材质")}
                        Btn{sym:"undo-2";enabled:false;hint:"撤销";surface:texture;fg:"white"}
                    }
                }
                Param{visible:labView.material===1;spec:["移动细线",0,70,.5,0];amount:labView.offset;onEdit:n=>labView.offset=n}
                RowBar{
                    Repeater{model:["轻柔","标准","明亮"]
                        Btn{required property int index;required property string modelData;text:modelData;active:w.glass===[48,75,100][index]
                            onClicked:{w.legacy=false;w.transparency=false;w.glass=[48,75,100][index]}}
                    }
                    Flex{}
                    T{text:"实色"} Toggle{checked:w.transparency;onClicked:w.transparency=checked}
                    T{text:"减少动态"} Toggle{checked:w.reduce;onClicked:w.reduce=checked}
                }
                Param{spec:["强度",0,100,1,75];amount:w.glass;onEdit:n=>w.glass=n}
                Param{spec:["倒角",1,6,.1,3.5];amount:w.bevel;onEdit:n=>w.bevel=n}
                Param{spec:["偏折",0,5,.1,2.4];amount:w.bend;onEdit:n=>w.bend=n}
                Param{spec:["高光",.3,1.6,.1,.9];amount:w.rim;onEdit:n=>w.rim=n}
                Param{spec:["阴影",0,3,.1,1.6];amount:w.lift;onEdit:n=>w.lift=n}
            }
        }
    }
}
