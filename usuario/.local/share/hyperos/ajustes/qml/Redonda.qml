// Boton redondo con flecha que llevan los elementos con detalles
import QtQuick
import "."
Rectangle { id: b; property bool clara: false; property string icono: "chevron_right"; signal toca(); width: 24; height: 24; radius: 12; color: clara ? "#338fe4" : "#505052"
    Simbolo { anchors.centerIn: parent; text: b.icono; tam: 17; color: b.clara ? "white" : "#b4b4b6" } Rectangle { anchors.fill: parent; radius: 12; color: "white"; opacity: m.pressed ? .2 : m.containsMouse ? .1 : 0; Behavior on opacity { Curva { dura: 130 } } } MouseArea { id: m; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: b.toca() } }
