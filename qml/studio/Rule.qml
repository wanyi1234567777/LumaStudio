import QtQuick
Rectangle {
 property bool vert: false
 width:vert?1:parent.width;height:vert?18:1;color:w.line
}
