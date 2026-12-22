import QtQuick
import "."
Item { id: b
    property string icono; property string ayuda; property bool activo: true; property bool puesto: false; property bool sube: false; property alias lleno: s.lleno; property alias tam: s.tam; property color tinte: Tema.texto; signal toca()
    width: 40; height: 40; opacity: activo ? 1 : .3
    Rectangle { anchors.fill: parent; radius: 12; color: "white"; opacity: b.puesto ? .13 : m.pressed ? .16 : m.containsMouse && b.activo ? .08 : 0; Behavior on opacity { Curva { dura: 200 } } }
    Simbolo { id: s; anchors.centerIn: parent; text: b.icono; color: b.tinte; scale: m.pressed ? .9 : 1; Behavior on scale { Curva { dura: 220 } } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; enabled: b.activo; onClicked: b.toca() }
    Rectangle { visible: opacity > .01; opacity: m.containsMouse && reposo.listo && b.ayuda ? 1 : 0; Behavior on opacity { Curva { dura: 160 } } z: 50; anchors.horizontalCenter: parent.horizontalCenter; y: b.sube ? -40 : parent.height + 4; width: at.width + 20; height: 28; radius: 9; color: "#2b2b2d"
        Text { id: at; anchors.centerIn: parent; text: b.ayuda; color: Tema.texto; font { family: Tema.letra; pixelSize: 12 } } }
    Timer { id: reposo; property bool listo: false; interval: 600; running: m.containsMouse; onTriggered: listo = true; onRunningChanged: if (!m.containsMouse) listo = false }
}
