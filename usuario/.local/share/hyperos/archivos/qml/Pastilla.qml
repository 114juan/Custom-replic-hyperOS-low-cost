import QtQuick
import "."
Rectangle { id: p
    property string texto; property string icono; property bool on: false; property bool llena: false; property color fondoOn: Tema.sel; property color letraOn: Tema.texto; property bool marcada: false; property real giro: 0; signal toca()
    implicitWidth: fila.width + 34; implicitHeight: 34; radius: height / 2; color: on ? fondoOn : llena ? "#2e2e30" : "transparent"; border { width: on || llena ? (marcada ? 2 : 0) : 1; color: marcada ? "#ffffff" : Tema.borde }
    Behavior on color { ColorAnimation { duration: 200 } }
    Row { id: fila; anchors.centerIn: parent
        Item { id: hu; property real k: p.icono !== "" ? 1 : 0; property string ic: p.icono || ic; Behavior on k { Curva { dura: 260 } } visible: k > .01; opacity: k; width: 26 * k; height: 19; anchors.verticalCenter: parent.verticalCenter; Simbolo { width: 19; height: 19; text: hu.ic; tam: 19; color: t.color; rotation: p.giro; Behavior on rotation { Curva { dura: 300 } } } }
        Text { id: t; anchors.verticalCenter: parent.verticalCenter; text: p.texto; color: p.on ? p.letraOn : p.llena ? Tema.texto : Tema.tenue; font { family: Tema.letra; pixelSize: 14; weight: p.on ? Font.Medium : Font.Normal } } }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: "white"; opacity: m.pressed ? .12 : m.containsMouse ? .05 : 0; Behavior on opacity { Curva { dura: 180 } } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: p.toca() }
}
