import QtQuick
import QtQuick.Window
import "."
Item { id: b
    property string icono; property string ayuda; property bool activo: true; property bool puesto: false; property bool sube: false; property alias lleno: s.lleno; property alias gesto: s.gesto; function haz() { s.haz() } property alias tam: s.tam; property color tinte: Tema.texto; signal toca()
    width: 40; height: 40; opacity: activo ? 1 : .3
    Rectangle { anchors.fill: parent; radius: 12; color: "white"; opacity: b.puesto ? .13 : m.pressed ? .16 : m.containsMouse && b.activo ? .08 : 0; Behavior on opacity { Curva { dura: 200 } } }
    Vivo { id: s; anchors.centerIn: parent; icono: b.icono; color: b.tinte; aprieta: m.pressed ? .9 : 1; Behavior on aprieta { Curva { dura: 220 } }
        gesto: ({ arrow_back: "izq", left_panel_close: "izq", arrow_forward: "der", left_panel_open: "der", search: "late", content_copy: "late", folder_zip: "late", tune: "media", add: "media", create_new_folder: "salta", restore_from_trash: "sube", eject: "sube", content_cut: "corta", delete: "mece", delete_forever: "mece", rotate_right: "vuelta" })[b.icono] || "" }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; enabled: b.activo; onPressed: { reposo.stop(); reposo.listo = false } onClicked: { s.haz(); b.toca() } }
    Rectangle { visible: opacity > .01; opacity: m.containsMouse && reposo.listo && b.ayuda && !b.puesto ? 1 : 0; Behavior on opacity { Curva { dura: 160 } } z: 50; x: { const c = (b.width - width) / 2; if (!reposo.listo) return c; const g = b.mapToItem(null, 0, 0).x, w = b.Window.width; return Math.max(8 - g, Math.min(c, w - g - width - 8)) } y: b.sube ? -40 : parent.height + 4; width: at.width + 20; height: 28; radius: 9; color: "#2b2b2d"
        Text { id: at; anchors.centerIn: parent; text: b.ayuda; color: Tema.texto; font { family: Tema.letra; pixelSize: 12 } } }
    Timer { id: reposo; property bool listo: false; interval: 600; running: m.containsMouse; onTriggered: listo = true; onRunningChanged: if (!m.containsMouse) listo = false }
}
