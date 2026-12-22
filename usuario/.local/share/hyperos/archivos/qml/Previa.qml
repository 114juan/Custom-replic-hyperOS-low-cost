// Vista previa con la barra espaciadora: la imagen crece desde su sitio
import QtQuick
import Hyper
import "."
Item { id: p
    property bool abierta: false; property var d: ({}); property rect desde; property string texto: ""; signal cerrada(); signal paso(int n); signal abre()
    anchors.fill: parent; visible: k > .01; z: 85; property real k: abierta ? 1 : 0; Behavior on k { Curva { dura: p.abierta ? 360 : 240 } }
    readonly property bool conFoto: !!d.mini
    property real va: 0; property int hacia: 0; Curva { id: entra; target: p; property: "va"; to: 0; dura: 320 } onPaso: n => hacia = n
    function ve(x, r) { if (abierta && hacia && x.ruta !== d.ruta) { va = hacia; entra.restart() } hacia = 0; d = x; desde = r; texto = !x.mini && !x.dir && (x.tipo === 9 || x.tipo === 10) ? Motor.texto(x.ruta) : ""; if (!abierta) { abierta = true; forceActiveFocus() } }
    function cierra() { if (abierta) { abierta = false; cerrada() } }
    Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Escape || e.key === Qt.Key_Space) cierra(); else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) { if (texto && e.key === Qt.Key_Down) fl.contentY = Math.min(Math.max(0, fl.contentHeight - fl.height), fl.contentY + 80); else paso(1) } else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) { if (texto && e.key === Qt.Key_Up) fl.contentY = Math.max(0, fl.contentY - 80); else paso(-1) } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { cierra(); abre() } }
    Rectangle { anchors.fill: parent; color: "black"; opacity: .94 * p.k; MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: p.cierra(); onWheel: w => p.paso(w.angleDelta.y < 0 ? 1 : -1) } }
    Item { id: marco; readonly property real aw: p.width - 80; readonly property real ah: p.height - 120; readonly property real rel: grande.status === Image.Ready && grande.implicitHeight ? grande.implicitWidth / grande.implicitHeight : 1; readonly property real fw: Math.min(aw, ah * rel, grande.status === Image.Ready ? grande.implicitWidth : 99999); readonly property real fh: fw / rel
        visible: p.conFoto; opacity: 1 - .75 * Math.abs(p.va); transform: Translate { x: 56 * p.va } x: p.desde.x + ((p.width - fw) / 2 - p.desde.x) * p.k; y: p.desde.y + ((p.height - 56 - fh) / 2 + 6 - p.desde.y) * p.k; width: p.desde.width + (fw - p.desde.width) * p.k; height: p.desde.height + (fh - p.desde.height) * p.k
        Image { anchors.fill: parent; source: p.conFoto && p.visible ? "image://mini/" + p.d.mini : ""; sourceSize: Qt.size(256, 256); asynchronous: true; opacity: grande.status === Image.Ready ? 0 : 1; fillMode: Image.PreserveAspectCrop }
        Image { id: grande; anchors.fill: parent; asynchronous: true; source: p.conFoto && p.visible ? "image://mini/" + p.d.mini + "|g" : ""; sourceSize: Qt.size(1366, 1366); mipmap: true; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
        Simbolo { visible: p.d.tipo === 2; anchors.centerIn: parent; text: "play_circle"; tam: 68; lleno: true; opacity: p.k; MouseArea { anchors.fill: parent; onClicked: { p.cierra(); p.abre() } } } }
    Rectangle { visible: p.texto !== ""; transform: Translate { x: 56 * p.va } anchors.horizontalCenter: parent.horizontalCenter; y: 26 + 18 * (1 - p.k); width: Math.min(p.width - 80, 860); height: p.height - 104; radius: 20; color: "#161618"; opacity: p.k * (1 - .75 * Math.abs(p.va)); MouseArea { anchors.fill: parent; onWheel: w => fl.contentY = Math.max(0, Math.min(Math.max(0, fl.contentHeight - fl.height), fl.contentY - w.angleDelta.y)) }
        Flickable { id: fl; anchors { fill: parent; margins: 20 } contentHeight: tx.height; clip: true; interactive: false; Text { id: tx; width: fl.width; text: p.texto; color: "#d8d8da"; wrapMode: Text.Wrap; textFormat: Text.PlainText; font { family: "monospace"; pixelSize: 13 } } } }
    Column { visible: !p.conFoto && p.texto === ""; anchors.centerIn: parent; spacing: 16; opacity: p.k * (1 - .75 * Math.abs(p.va)); transform: Translate { x: 56 * p.va; y: 18 * (1 - p.k) } Image { anchors.horizontalCenter: parent.horizontalCenter; width: 132; height: 132; sourceSize: Qt.size(132, 132); source: p.d.icono ? "image://ico/" + p.d.icono : "" } }
    Column { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 } spacing: 3; opacity: p.k
        Text { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, p.width - 80); text: p.d.nombre || ""; elide: Text.ElideMiddle; color: Tema.texto; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 15 } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: (p.d.tipoTexto || "") + "   |   " + (p.d.tam || "") + "   |   " + (p.d.fecha || ""); color: Tema.tenue; font { family: Tema.letra; pixelSize: 12 } } }
}
