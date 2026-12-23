import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts

ApplicationWindow {
    id: root
    required property var session
    required property url sample
    width: 940; height: 654
    minimumWidth: 600; minimumHeight: 410
    visible: false
    color: "#11141b"
    title: "Luma Studio   /   图像链路验证"
    font.family: "Microsoft YaHei UI"
    FileDialog {
        id: picker
        title: "选择测试图像"
        nameFilters: ["图像 (*.png *.jpg *.jpeg *.bmp *.webp *.tif *.tiff)"]
        onAccepted: root.session.open(selectedFile)
    }
    component Action: Button {
        id: control
        property bool primary: false
        implicitWidth: 112; implicitHeight: 38
        background: Rectangle {
            radius: 12
            color: control.down ? "#687491" : control.primary ? "#c7d8ff" :
                   control.hovered ? "#3b4354" : "#252b36"
        }
        contentItem: Text {
            text: control.text; color: control.primary ? "#152344" : "#ffffff"
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.pixelSize: 14
        }
    }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 24; spacing: 16
        RowLayout {
            spacing: 10
            Text { text: "图像验证"; color: "white"; font.pixelSize: 22; font.bold: true }
            Item { Layout.fillWidth: true }
            Action { text: "打开图片"; onClicked: picker.open() }
            Action {
                objectName: "toggle"
                text: root.session.gray ? "恢复原图" : "转为灰度"
                primary: true; enabled: root.session.revision > 0
                onClicked: root.session.toggle()
            }
        }
        Image {
            objectName: "preview"
            Layout.fillWidth: true; Layout.fillHeight: true
            Layout.minimumHeight: 0; Layout.minimumWidth: 0
            Layout.preferredWidth: 1; Layout.preferredHeight: 1
            fillMode: Image.PreserveAspectFit; cache: false
            source: root.session.revision ? "image://preview/" + root.session.revision : ""
        }
        RowLayout {
            Text {
                Layout.fillWidth: true; elide: Text.ElideMiddle
                text: root.session.status; color: "#adb6c7"; font.pixelSize: 13
            }
            Text {
                text: root.session.gray ? "灰度  ·  8 bit" : "彩色  ·  RGB"
                color: "#c7d8ff"; font.pixelSize: 13
            }
        }
    }
}

