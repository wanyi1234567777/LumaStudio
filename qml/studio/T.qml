import QtQuick
Text {
    property int px: 13
    property bool bold: false
    property bool dim: false
    font.family: "Microsoft YaHei UI"
    font.pixelSize: px
    font.weight: bold ? Font.DemiBold : Font.Normal
    color: dim ? w.muted : w.ink
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
    textFormat: Text.PlainText
    renderType: Text.QtRendering
}
