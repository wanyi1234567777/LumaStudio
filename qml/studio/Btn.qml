import QtQuick
import QtQuick.Controls.Basic
AbstractButton {
    id: b
    property string sym
    property string hint
    property bool filled: false
    property bool active: false
    property bool soft: false
    property bool pill: false
    property bool danger: false
    property int size: 17
    property int px: 13
    property color fg: filled || danger && hovered ? "white" : active && (!surface||w.legacy) ? w.accent : w.ink
    implicitWidth: Math.max(32,content.implicitWidth + (text?22:14))
    implicitHeight: 32
    hoverEnabled: true
    opacity: enabled?1:.38
    Accessible.name: hint || text
    ToolTip.visible: hovered && !!hint && !pressed
    ToolTip.delay: 460
    ToolTip.text: hint
    property Surface surface
    property int glassKind: filled?1:0
    property bool segment: false
    property bool keyHeld: false
    readonly property bool optical: !!surface && !w.legacy && !segment && !danger
    readonly property bool held: enabled && (down||keyHeld) && (w.active||!!captureMode)
    property real compression: held && !w.reduce ? 1 : 0
    property real heat: enabled && hovered && (w.active||!!captureMode) ? 1 : 0
    Behavior on heat { NumberAnimation {duration:w.reduce?0:112; easing.type:Easing.OutCubic} }
    Behavior on compression { NumberAnimation {duration:w.reduce?0:b.held?90:165; easing.type:Easing.OutCubic} }
    focusPolicy: Qt.StrongFocus
    Keys.onPressed: e=>{
        if(e.key===Qt.Key_Return||e.key===Qt.Key_Enter){e.accepted=true; if(!e.isAutoRepeat)keyHeld=true}
    }
    Keys.onReleased: e=>{
        if(keyHeld&&!e.isAutoRepeat&&(e.key===Qt.Key_Return||e.key===Qt.Key_Enter)){
            keyHeld=false;e.accepted=true;b.click()
        }
    }
    onActiveFocusChanged: if(!activeFocus)keyHeld=false
    Connections {target:w;function onActiveChanged(){if(!w.active)b.keyHeld=false}}
    HoverHandler {id:tracking;enabled:b.enabled&&!w.reduce&&!!b.surface;blocking:false}
    readonly property point direction: tracking.hovered ?
        Qt.point(tracking.point.position.x*2/width-1,tracking.point.position.y*2/height-1) : Qt.point(0,0)
    scale: w.legacy && down && !w.reduce ? .955 : 1
    Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
    background: Item {
      Loader {
        anchors.fill:parent
        active:b.optical && (b.filled||b.active||b.soft||b.heat>0||b.held)
        opacity:b.filled||b.active||b.soft ? 1 : Math.max(b.heat,b.held?1:0)
        sourceComponent: Lens {
            surface:b.surface; corner:b.pill?height/2:Math.min(height/2,10)
            kind:b.glassKind;warmth:b.heat;pressure:b.compression;pointer:b.direction
        }
      }
      Rectangle {anchors.fill:parent; visible:!b.optical && (!b.segment||w.legacy||!b.active)
       
        radius: b.pill ? height/2 : 8
        border.color: b.visualFocus ? w.accent : b.filled ? "#55d8edff" : b.soft ? w.line : "transparent"
        color: b.danger && b.hovered?"#c42b1c":b.filled?(b.down?"#065dc0":b.hovered?"#258bff":"#0875e7"):
            b.down?w.pressed:b.active?w.pick:b.hovered?w.hover:b.soft?w.field:"transparent"
        Behavior on color {ColorAnimation{duration:w.reduce?0:100}}
        Rectangle {
            visible: b.filled||b.active
            anchors.fill: parent;radius:parent.radius
            gradient: Gradient {
                GradientStop{position:0;color:"#24ffffff"}
                GradientStop{position:.48;color:"#04ffffff"}
                GradientStop{position:1;color:"#09002255"}
            }
        }
    }
      Rectangle {anchors.fill:parent;anchors.margins:-2;radius:b.pill?height/2:11
          visible:b.visualFocus || (b.focus && b.focusReason===Qt.TabFocusReason);color:"transparent";border.color:w.accent;border.width:2}
    }
    contentItem: Item {
        Row {
            id: content; anchors.centerIn: parent; spacing:7
            Icon {name:b.sym;side:b.size;ink:b.fg;visible:!!name;anchors.verticalCenter:parent.verticalCenter}
            T {text:b.text;visible:!!text;color:b.fg;px:b.px;bold:b.filled||b.active;anchors.verticalCenter:parent.verticalCenter}
        }
    }
}
