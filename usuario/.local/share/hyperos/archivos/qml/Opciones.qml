// Vista y orden (icono de deslizadores)
import QtQuick
import Hyper
import "."
Item { id: o
    property bool abierto: false; property int estilo: 0; property bool categoria: false; signal ponEstilo(int e); signal cerrado()
    anchors.fill: parent; visible: k > .01; z: 80; property real k: abierto ? 1 : 0; Behavior on k { Curva { dura: o.abierto ? 280 : 150 } }
    function abre() { abierto = true; forceActiveFocus() } function cierra() { if (abierto) { abierto = false; cerrado() } }
    Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Escape) cierra(); else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_3) o.ponEstilo(e.key - Qt.Key_1) }
    MouseArea { anchors.fill: parent; enabled: o.abierto; acceptedButtons: Qt.AllButtons; onPressed: o.cierra(); onWheel: w => {} }
    Rectangle { x: parent.width - width - 16; y: 54; width: 290; height: c.height + 32; radius: 22; color: "#242426"; border { width: 1; color: "#303033" } opacity: o.k; scale: .95 + .05 * o.k; layer.enabled: o.k < 1; layer.smooth: true; transformOrigin: Item.TopRight
        MouseArea { anchors.fill: parent }
        component Tit: Text { color: Tema.tenue; font { family: Tema.letra; pixelSize: 12 } }
        component Interruptor: Item { id: it; property string t; property bool on; signal toca(); width: c.width; height: 34; Text { anchors.verticalCenter: parent.verticalCenter; text: it.t; color: Tema.texto; font { family: Tema.letra; pixelSize: 14 } }
            Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 44; height: 26; radius: 13; color: it.on ? Tema.azul : "#3a3a3d"; Behavior on color { ColorAnimation { duration: 200 } } Rectangle { property real q: it.on ? 1 : 0; Behavior on q { Curva { dura: 260 } } y: 3; x: 3 + q * (38 - width); width: mi.pressed ? 24 : 20; Behavior on width { Curva { dura: 180 } } height: 20; radius: 10; color: "white" } } MouseArea { id: mi; anchors.fill: parent; onClicked: it.toca() } }
        Column { id: c; x: 16; y: 16; width: parent.width - 32; spacing: 10
            Tit { text: "Vista" }
            Rectangle { width: parent.width; height: 60; radius: 16; color: "#1a1a1c"
                Rectangle { y: 3; x: 3 + o.estilo * (parent.width - 6) / 3; width: (parent.width - 6) / 3; height: 54; radius: 14; color: "#38383b"; Behavior on x { Curva { dura: 320 } } }
                Row { anchors.fill: parent; anchors.margins: 3; Repeater { model: [["view_list", "Lista"], ["grid_view", "Cuadrícula"], ["photo_library", "Mosaico"]]; Item { required property var modelData; required property int index; width: parent.width / 3; height: 54; Column { anchors.centerIn: parent; Vivo { id: vv; readonly property bool mio: o.estilo === parent.parent.index; onMioChanged: if (mio && o.abierto) haz(); gesto: "late"; anchors.horizontalCenter: parent.horizontalCenter; icono: parent.parent.modelData[0]; color: mio ? Tema.texto : "#b4b4b6"; Behavior on color { ColorAnimation { duration: 200 } } } Text { text: parent.parent.modelData[1]; color: Tema.texto; font { family: Tema.letra; pixelSize: 11 } } } MouseArea { anchors.fill: parent; onClicked: o.ponEstilo(parent.index) } } } } }
            Item { id: ta; property real q: o.estilo > 0 ? 1 : 0; Behavior on q { enabled: o.k === 1; Curva { dura: 280 } } visible: q > .004; width: parent.width; height: (52 + 10) * q - 10; opacity: Math.max(0, 2 * q - 1); clip: q < 1
              Tit { text: "Tamaño" }
              Item { y: 26; width: parent.width; height: 26; Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: "#38383b"; Rectangle { height: 6; radius: 3; width: bola.x + 10; color: Tema.azul } } Rectangle { id: bola; anchors.verticalCenter: parent.verticalCenter; x: (Motor.zoom - .7) / 1.5 * (parent.width - 20); width: 20; height: 20; radius: 10; color: "white"; scale: mz.pressed ? 1.18 : 1; Behavior on scale { Curva { dura: 200 } } }
                MouseArea { id: mz; anchors.fill: parent; function p(x) { Motor.zoom = Math.round((.7 + Math.max(0, Math.min(1, (x - 10) / (width - 20))) * 1.5) * 10) / 10 } onPressed: e => p(e.x); onPositionChanged: e => p(e.x) } } }
            Tit { text: o.categoria ? "Agrupado por fecha" : "Ordenar por" }
            Grid { visible: !o.categoria; columns: 2; spacing: 8; Repeater { model: [["nombre", "Nombre"], ["fecha", "Fecha"], ["tam", "Tamaño"], ["tipo", "Tipo"]]; Pastilla { required property var modelData; width: (c.width - 8) / 2; texto: modelData[1]; icono: Motor.orden === modelData[0] ? "arrow_upward" : ""; giro: on && Motor.baja ? 180 : 0; llena: true; on: Motor.orden === modelData[0]; fondoOn: Tema.azul; onToca: { if (Motor.orden === modelData[0]) Motor.baja = !Motor.baja; else { Motor.baja = false; Motor.orden = modelData[0] } } } } }
            Interruptor { visible: !o.categoria; t: "Mostrar ocultos"; on: Motor.ocultos; onToca: Motor.ocultos = !Motor.ocultos }
        } }
}
