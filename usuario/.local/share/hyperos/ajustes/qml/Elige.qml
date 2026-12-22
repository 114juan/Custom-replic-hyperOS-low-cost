// Menu de opciones que sale junto a la fila; la elegida lleva marca
import QtQuick
import "."
Item { id: m
    property var ops: []; property int puesta: -1; property int cur: -1; property bool abierto: false; property var hecho: null; property var vuelve: null; property real der: 0; property real py: 0; property real alto: 0; property var quieto: null
    anchors.fill: parent; visible: caja.k > .01; z: 95
    function abre(item, lista, actual, f) { const p = item.mapToItem(m, 0, 0); ops = lista; puesta = actual; cur = Math.max(0, actual); hecho = f; vuelve = item; der = p.x + item.width - 6; py = p.y; alto = item.height; quieto = null; abierto = true; forceActiveFocus(); l.positionViewAtIndex(cur, ListView.Contain) }
    function cierra() { if (!abierto) return; abierto = false; if (vuelve) vuelve.forceActiveFocus() }
    function haz(i) { if (!abierto || i < 0) return; const f = hecho, v = ops[i].v, igual = i === puesta; puesta = i; cierra(); if (!igual) f(v) }
    function pasa(i, a, x, y) { const p = a.mapToItem(m, x, y); if (quieto && Math.abs(p.x - quieto.x) + Math.abs(p.y - quieto.y) > 2) cur = i; if (!quieto) quieto = p }   // el raton solo elige si se mueve
    Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Escape || e.key === Qt.Key_Left) cierra(); else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) cur = (cur + 1) % ops.length; else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) cur = (cur + ops.length - 1) % ops.length; else if (e.key === Qt.Key_Home) cur = 0; else if (e.key === Qt.Key_End) cur = ops.length - 1; else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) haz(cur) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; enabled: m.abierto; onPressed: m.cierra(); onWheel: w => {} }
    FontMetrics { id: tm; font { family: Tema.letra; pixelSize: 15 } }
    function anchoDe() { let w = 0; for (const o of ops) { w = Math.max(w, tm.advanceWidth(o.t)) } return Math.ceil(Math.min(420, Math.max(170, w + 74))) }
    Rectangle { id: caja; property real k: m.abierto ? 1 : 0; Behavior on k { Curva { dura: m.abierto ? 280 : 150 } } width: m.anchoDe(); height: Math.min(m.height - 16, m.ops.length * 42 + 12, 432); readonly property bool arriba: m.py + m.alto + height - 6 > m.height
        x: Math.max(8, Math.min(m.width - width - 8, m.der - width)); y: Math.max(8, arriba ? Math.min(m.height - height - 8, m.py - height + 8) : m.py + m.alto - 8); radius: 18; color: Tema.flota; border { width: 1; color: "#39393c" } opacity: k; scale: .94 + .06 * k; layer.enabled: k < 1; layer.smooth: true; transformOrigin: arriba ? Item.BottomRight : Item.TopRight
        ListView { id: l; anchors { fill: parent; margins: 6 } model: m.ops.length; clip: contentHeight > height; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds; currentIndex: m.cur; highlightMoveDuration: 1; highlightFollowsCurrentItem: true
            highlight: Rectangle { radius: 12; color: "white"; opacity: .09 }
            delegate: Item { required property int index; readonly property var d: m.ops[index] || ({}); width: l.width; height: 42
                Text { anchors { left: parent.left; leftMargin: 13; right: ma.left; rightMargin: 6; verticalCenter: parent.verticalCenter } text: parent.d.t || ""; color: parent.index === m.puesta ? Tema.desliza : Tema.texto; elide: Text.ElideRight; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 15; weight: parent.index === m.puesta ? Font.Medium : Font.Normal } }
                Simbolo { id: ma; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: 22; visible: parent.index === m.puesta; text: "check"; tam: 20; color: Tema.desliza }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: m.pasa(parent.index, this, mouseX, mouseY); onPositionChanged: e => m.pasa(parent.index, this, e.x, e.y); onClicked: m.haz(parent.index) } } } }
}
