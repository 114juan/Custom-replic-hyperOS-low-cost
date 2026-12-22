import QtQuick
import "."
Rectangle { id: p
    property string texto; property string icono; property bool on: false; property bool llena: false; property color fondoOn: Tema.sel; property color letraOn: Tema.texto; property bool marcada: false; signal toca()
    implicitWidth: fila.width + 34; implicitHeight: 34; radius: height / 2; color: on ? fondoOn : llena ? "#2e2e30" : "transparent"; border { width: on || llena ? (marcada ? 2 : 0) : 1; color: marcada ? "#ffffff" : Tema.borde }
    Behavior on color { ColorAnimation { duration: 200 } }
    Row { id: fila; anchors.centerIn: parent; spacing: 7
        Simbolo { visible: p.icono !== ""; anchors.verticalCenter: parent.verticalCenter; text: p.icono; tam: 19; color: t.color }
        Text { id: t; anchors.verticalCenter: parent.verticalCenter; text: p.texto; color: p.on ? p.letraOn : p.llena ? Tema.texto : Tema.tenue; font { family: Tema.letra; pixelSize: 14; weight: p.on ? Font.Medium : Font.Normal } } }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: "white"; opacity: m.pressed ? .12 : m.containsMouse ? .05 : 0; Behavior on opacity { Curva { dura: 180 } } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: p.toca() }
}
