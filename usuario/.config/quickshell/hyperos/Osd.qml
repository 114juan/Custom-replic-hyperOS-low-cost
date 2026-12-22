// Deslizador flotante al cambiar volumen o brillo (borde derecho, como en la tablet); con el volumen salen debajo mudo y silencio
import Quickshell
import QtQuick
PanelWindow {
    id: o
    property string tipo: "vol"; property real valor: 0; property bool mudo: false; property bool silencio: false; property bool activa: false
    signal cambia(string t, real x); signal calla(); signal silencia(); signal mas()
    function muestra(t, x, m) { tipo = t; valor = x; mudo = m; activa = true; fin.restart() }
    Timer { id: fin; interval: 1500; onTriggered: if (sobre.hovered) restart(); else o.activa = false }
    anchors { right: true } margins.right: viva ? 0 : -400
    exclusionMode: ExclusionMode.Ignore; aboveWindows: true; focusable: false; color: "transparent"
    readonly property bool conMas: tipo === "vol"
    // nunca se oculta: al ocultar un panel, Quickshell recoloca todos los demas y sacaba de la pantalla la capa abierta
    readonly property bool viva: activa || ok.val > .01; implicitWidth: 78; implicitHeight: 294
    mask: Region { x: o.viva ? 0 : 77; width: o.viva ? 78 : 1; height: !o.viva ? 1 : o.conMas ? 294 : 190 }   // en reposo, 1 px: vacia del todo, el marco del gestor de ventanas se queda los clics
    HoverHandler { id: sobre }
    Resorte { id: ok; meta: o.activa ? 1 : 0; entra: .4; sale: .3 }
    component Pieza: Item { id: pz; property int n: 0; readonly property real k: rk.val; Resorte { id: rk; meta: o.activa ? 1 : 0; retraso: 45 * pz.n; entra: .4; sale: .26 } opacity: Math.min(1, k * 1.4); transform: Translate { x: 78 * (1 - k) } width: 62; visible: o.viva && k > .005 }
    component Pildora: Pieza { id: pi; property string icono: ""; property string otro: ""; property string gesto: "late"; property bool on: false; signal toca(); height: 42; visible: o.viva && o.conMas && k > .005
        Rectangle { anchors.fill: parent; radius: 21; color: pi.on ? Tema.claro : mp.containsMouse ? "#3a3a3d" : "#2b2b2d"; Behavior on color { ColorAnimation { duration: 180 } } Hunde { id: hu; zona: mp; a: .92 } scale: hu.val; layer { enabled: hu.val !== 1; smooth: true }
            Vivo { anchors.centerIn: parent; icono: pi.icono; otro: pi.otro; tachado: pi.on; gesto: pi.gesto; onTachadoChanged: if (!tachado) haz(); tam: 23; color: pi.on ? Tema.rojo : Tema.texto; Behavior on color { ColorAnimation { duration: 180 } } } }
        MouseArea { id: mp; anchors.fill: parent; hoverEnabled: true; onClicked: { pi.toca(); fin.restart() } } }
    Pieza { height: 190
        Barra { anchors.fill: parent; color: "#2b2b2d"; valor: o.mudo ? 0 : o.valor; tinte: o.tipo === "vol" ? Tema.azul : "#ff9f0a"
            tipo: o.tipo; mudo: o.mudo
            onMueve: x => { o.valor = x; o.mudo = false; o.cambia(o.tipo, x); fin.restart() } }
        Item { width: 62; height: 34; visible: o.conMas; Simbolo { anchors.centerIn: parent; text: "more_horiz"; tam: 22; color: o.valor > .88 && !o.mudo ? "#8a8a8e" : "#c8c8ca" } MouseArea { anchors.fill: parent; onClicked: { o.activa = false; o.mas() } } } }
    Pildora { n: 1; y: 200; icono: "volume_up"; otro: "volume_off"; on: o.mudo; onToca: o.calla() }
    Pildora { n: 2; y: 252; icono: "notifications"; otro: "notifications_off"; gesto: "campana"; on: o.silencio; onToca: o.silencia() }
}
