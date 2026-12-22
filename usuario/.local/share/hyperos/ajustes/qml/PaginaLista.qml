// Pagina con buscador y lista larga: solo existen las filas que se ven
import QtQuick
import "."
Pagina { id: p
    property var elementos: []; property Component fila; property string pista: "Buscar"; property alias texto: c.text; property string vacio: "No hay resultados"; property alias campo: c; property alias arriba: cab.data; signal busca(string s)
    rollo.visible: false
    Component.onCompleted: c.enfoca()
    Column { id: cab; parent: p; z: 4; x: Math.round((p.width - p.ancho) / 2); y: 54; width: p.ancho; spacing: Tema.hueco; opacity: p.fase(0); transform: Translate { y: 16 * (1 - p.fase(0)) } Campo { id: c; width: parent.width; icono: "search"; pista: p.pista; onCambia: s => { espera.restart() } } }
    Timer { id: espera; interval: 90; onTriggered: { p.busca(c.text); l.positionViewAtBeginning() } }
    ListView { id: l; parent: p; x: Math.round((p.width - p.ancho) / 2); width: p.ancho; anchors { top: cab.bottom; topMargin: Tema.hueco; bottom: parent.bottom } clip: true; boundsBehavior: Flickable.StopAtBounds; cacheBuffer: 300; reuseItems: true; model: p.elementos.length; delegate: p.fila; opacity: p.fase(1); transform: Translate { y: 16 * (1 - p.fase(1)) } footer: Item { width: 1; height: 24 }
        readonly property real tope: Math.max(0, contentHeight - height); function lleva(y) { if (!mu.running) mu.salta(contentY); mu.meta = Math.max(0, Math.min(tope, y)) } Resorte { id: mu; z: 1; resp: .34; fin: .3; onValChanged: if (running) l.contentY = val } onMovementStarted: mu.running = false
        MouseArea { parent: l; anchors.fill: parent; acceptedButtons: Qt.NoButton; z: 10; onWheel: w => { if (w.pixelDelta.y) { mu.running = false; l.contentY = Math.max(0, Math.min(l.tope, l.contentY - w.pixelDelta.y)) } else l.lleva((mu.running ? mu.meta : l.contentY) - w.angleDelta.y * .95) } } }
    Text { parent: p; x: (p.width - width) / 2; y: cab.y + cab.height + 60; visible: p.elementos.length === 0; text: p.vacio; color: Tema.tenue; font { family: Tema.letra; pixelSize: 15 } }
    function paso(n) { let i = l.currentIndex; const a = l.itemAtIndex(i); if (!a || !a.activeFocus) i = n > 0 ? l.indexAt(5, l.contentY + 5) : -1; else i += n; if (i < 0) { c.entrada.forceActiveFocus(); return } if (i >= l.count) return; l.currentIndex = i; l.positionViewAtIndex(i, ListView.Contain); const x = l.itemAtIndex(i); if (x) x.forceActiveFocus() }
}
