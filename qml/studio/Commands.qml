import QtQuick
import QtQuick.Controls.Basic

Item {
    required property var host
    required property var view
    readonly property bool typing: host.activeFocusItem instanceof TextInput || host.activeFocusItem instanceof TextEdit
    readonly property bool free: !typing && !host.dialog && !host.saving && !host.picking
    readonly property bool editing: free && host.page===0 && host.loading<0
    Shortcut{sequence:"Ctrl+O";enabled:free;onActivated:host.openFiles()}
    Shortcut{sequence:"Ctrl+S";enabled:editing;onActivated:host.saveDoc(false)}
    Shortcut{sequence:"Ctrl+Shift+S";enabled:editing;onActivated:host.saveDoc(true)}
    Shortcut{sequence:"Ctrl+E";enabled:free;onActivated:host.exportCopy()}
    Shortcut{sequence:"Ctrl+W";enabled:free;onActivated:host.closeCurrent(false)}
    Shortcut{sequence:"Ctrl+Z";enabled:editing;onActivated:layers.undoLast()}
    Shortcut{sequence:"Ctrl+Y";enabled:editing;onActivated:layers.redoLast()}
    Shortcut{sequence:"Ctrl+Tab";enabled:free&&host.docs.length>0;onActivated:host.openDoc((host.current+1)%host.docs.length)}
    Shortcut{sequence:"Ctrl+0";enabled:editing;onActivated:view.fit()}
    Shortcut{sequence:"Ctrl+1";enabled:editing;onActivated:view.actual()}
    Shortcut{sequence:"Ctrl+,";enabled:free;onActivated:host.dialog="settings"}
    Shortcut{sequence:"F1";enabled:free;onActivated:host.dialog="keys"}
    Shortcut{sequence:"F6";enabled:editing;onActivated:host.hidePanels()}
    Shortcut{sequence:"F7";enabled:editing;onActivated:{host.parallel=!host.parallel;host.compare=true}}
    Shortcut{sequence:"F8";enabled:!!captureMode||host.dialog==="material";onActivated:host.legacy=!host.legacy}
    Shortcut{sequence:"F9";enabled:!!captureMode||host.dialog==="material";onActivated:host.dialog=host.dialog?"":"material"}
    readonly property bool layerKeys:editing&&host.op==="select"
    Shortcut{sequence:"[";enabled:layerKeys&&layers.freehand;onActivated:layers.adjustSize(-2)}
    Shortcut{sequence:"]";enabled:layerKeys&&layers.freehand;onActivated:layers.adjustSize(2)}
    Shortcut{sequence:"Left";enabled:layerKeys&&layers.mode==="move";onActivated:layers.nudge(-1,0)}
    Shortcut{sequence:"Right";enabled:layerKeys&&layers.mode==="move";onActivated:layers.nudge(1,0)}
    Shortcut{sequence:"Up";enabled:layerKeys&&layers.mode==="move";onActivated:layers.nudge(0,-1)}
    Shortcut{sequence:"Down";enabled:layerKeys&&layers.mode==="move";onActivated:layers.nudge(0,1)}
    Shortcut{sequences:["Return","Enter"];enabled:layerKeys&&!!layers.draft&&!layers.painting;onActivated:layers.applyDraft()}
    Shortcut{sequence:"Escape";enabled:!typing&&!host.saving&&!host.picking;onActivated:host.dismiss()}
}
