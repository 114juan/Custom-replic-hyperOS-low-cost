// Menu contextual: raton y teclado
import QtQuick
import "."
Item { id: m
    property var ops: []; property real px: 0; property real py: 0; property int cur: -1; property bool abierto: false; property var quieto: null; signal cerrado(); signal otro(real x, real y)
    // el raton solo elige si se mueve: que el menu salga debajo no cuenta
    function pasa(i, a, x, y) { const p = a.mapToItem(m, x, y); if (quieto && Math.abs(p.x - quieto.x) + Math.abs(p.y - quieto.y) > 2 && !ops[i].sep && !ops[i].off) cur = i; if (!quieto) quieto = p }
    anchors.fill: parent; visible: caja.k > .01; z: 80
    function abre(x, y, lista, conTeclado) { ops = lista; px = x; py = y; cur = conTeclado ? 0 : -1; quieto = null; abierto = true; forceActiveFocus() }
    function cierra() { if (!abierto) return; abierto = false; cerrado() }
    function haz(i) { const o = ops[i]; if (!o || o.off || o.sep) return; cierra(); o.f() }
    function paso(d) { let i = cur; for (let n = 0; n < ops.length; n++) { i = (i + d + ops.length) % ops.length; if (!ops[i].sep && !ops[i].off) { cur = i; return } } }
    Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Escape || e.key === Qt.Key_Menu) cierra(); else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) paso(1); else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) paso(-1); else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) haz(cur) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; enabled: m.abierto; onPressed: e => { m.cierra(); if (e.button === Qt.RightButton) m.otro(e.x, e.y) } onWheel: w => {} }
    Rectangle { id: caja; property real k: m.abierto ? 1 : 0; Behavior on k { Curva { dura: m.abierto ? 260 : 150 } } width: 252; height: col.height + 14; x: Math.max(8, Math.min(m.width - width - 8, m.px)); y: Math.max(8, Math.min(m.height - height - 8, m.py)); radius: 18; color: "#242426"; border { width: 1; color: "#303033" }
        opacity: k; scale: .94 + .06 * k; layer.enabled: k < 1; layer.smooth: true; transformOrigin: m.px > x + width / 2 ? (m.py > y + height / 2 ? Item.BottomRight : Item.TopRight) : (m.py > y + height / 2 ? Item.BottomLeft : Item.TopLeft)
        MouseArea { anchors.fill: parent }
        Rectangle { readonly property Item o: m.cur >= 0 ? rep.itemAt(m.cur) : null; visible: o !== null; x: 7; width: parent.width - 14; y: o ? o.y + 7 : 0; height: 34; radius: 11; color: "white"; opacity: .1 }
        Column { id: col; x: 7; y: 7; width: parent.width - 14
            Repeater { id: rep; model: m.ops
                Item { required property var modelData; required property int index; width: col.width; height: modelData.sep ? 9 : 34; opacity: modelData.off ? .35 : 1
                    Rectangle { visible: !!parent.modelData.sep; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: "#363639" }
                    Simbolo { visible: !parent.modelData.sep; x: 10; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.icono || ""; tam: 19; color: parent.modelData.rojo ? "#ff6b63" : "#d0d0d2" }
                    Text { visible: !parent.modelData.sep; anchors { left: parent.left; leftMargin: 40; right: at.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: parent.modelData.t || ""; color: parent.modelData.rojo ? "#ff6b63" : Tema.texto; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 14 } }
                    Text { id: at; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: parent.modelData.tecla || ""; color: "#77777a"; font { family: Tema.letra; pixelSize: 11 } }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: m.pasa(parent.index, this, mouseX, mouseY); onPositionChanged: e => m.pasa(parent.index, this, e.x, e.y); onClicked: m.haz(parent.index) } } } } }
}
