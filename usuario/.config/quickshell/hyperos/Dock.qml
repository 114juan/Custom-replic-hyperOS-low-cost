// Dock propio: se esconde bajando hasta fundirse con la linea gris cuando una ventana lo taparia
import Quickshell
import QtQuick
PanelWindow {
    id: k
    property bool tapado: false; property bool oculto: false; property alias apps: vista.apps; property alias abiertas: vista.abiertas; property alias actual: vista.actual; property alias globos: vista.globos
    property bool encima: false
    // con algo a pantalla completa se funde y sale de la pantalla: asi picom deja que el video vaya directo, sin componer.
    // solo se mueve con las capas cerradas: al recolocar un panel, Quickshell recoloca tambien los siguientes
    property bool plena: false; onPlenaChanged: ajusta(); property bool retirado: false; property bool lejos: false; margins.bottom: lejos ? -400 : 0
    function ajusta() { if (oculto) return; retirado = plena; if (plena) leja.restart(); else { leja.stop(); lejos = false } }
    onOcultoChanged: if (!oculto) ajusta()
    Timer { id: leja; interval: 260; onTriggered: if (k.retirado && !k.oculto) k.lejos = true }
    Resorte { id: ret; meta: k.retirado ? 0 : 1; entra: .34; sale: .2 }
    readonly property bool fuera: !tapado || encima
    function centro(id) { return vista.centro(id, fuera) }
    signal toca(var app, real x, real y, int boton); signal cajon(); signal recientes()
    anchors { bottom: true } implicitWidth: 560; implicitHeight: 112
    exclusionMode: ExclusionMode.Ignore; aboveWindows: true; focusable: false; color: "transparent"
    // escondido solo escucha la franja de la linea: el resto de la pantalla sigue siendo de la ventana
    // desplegado, solo la caja, la flecha y la linea: lo transparente de alrededor deja pasar los clics
    // OJO: en X11 el recorte tambien corta el dibujo, asi que mientras se mueve tiene que caber todo (si no, se ve un bloque cuadrado)
    readonly property int fase: vista.d <= 0 ? 0 : dd.running || vista.d < 1 ? 1 : 2
    mask: Region { x: fase === 1 ? 0 : 51; y: fase === 1 ? 0 : 98; width: fase === 1 ? 560 : 458; height: fase === 1 ? 112 : 14; readonly property int fase: k.fase
        Region { x: k.fase === 2 ? (560 - vista.cajaW) / 2 - 8 : 51; y: k.fase === 2 ? 26 : 98; width: k.fase === 2 ? vista.cajaW + 16 : 458; height: k.fase === 2 ? 86 : 14 }
        Region { x: 248; y: k.fase === 2 ? 0 : 98; width: 64; height: k.fase === 2 ? 28 : 14 } }
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton
        onContainsMouseChanged: if (containsMouse) { sale.stop(); entra.restart() } else { entra.stop(); sale.restart() }
        onClicked: e => { entra.stop(); if (vista.d > .9 && e.y > height - 15) k.recientes(); else k.encima = true }
        DockVista { id: vista; menu: true; anchors.fill: parent; d: dd.val; extra: k.oculto ? 0 : ret.val; fondo: k.tapado; onToca: (a, x, y, b) => k.toca(a, x, y, b); onCajon: k.cajon() }
        Resorte { id: dd; meta: k.fuera ? 1 : 0; vale: !k.oculto; z: 1; entra: .42; sale: .48 }   // tapado por una capa cambia de golpe: animarlo sin que se vea costaba fotogramas
    }
    Timer { id: entra; interval: 130; onTriggered: k.encima = true }
    Timer { id: sale; interval: 420; onTriggered: k.encima = false }
}
