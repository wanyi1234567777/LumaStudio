import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
Item {
    id: i
    property string name
    property int side: 17
    property color ink: w.ink
    width:side;height:side
    IconImage {
        anchors.fill:parent
        source:i.name?Qt.resolvedUrl("qrc:/assets/icons/"+i.name+".svg"):""
        sourceSize:Qt.size(i.side,i.side);color:i.ink
    }
}
