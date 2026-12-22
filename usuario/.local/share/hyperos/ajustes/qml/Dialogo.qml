// Tarjeta central: avisos, contraseñas, codigos y captura de atajos.
// abre({titulo, texto, campos: [{id, pista, texto, oculto}], elige: {id, titulo, ops, v}, codigo, botones: [{t, azul, rojo, f(datos)}], alCerrar})
import QtQuick
import QtQuick.Window
import "."
FocusScope { id: h
    property var d: ({}); property bool abierto: false; property string error: ""; property bool ocupado: false; property var vuelve: null; property var elegido: null; property string codigo: ""
    anchors.fill: parent; visible: k > .01; z: 90; property real k: abierto ? 1 : 0; Behavior on k { Curva { dura: h.abierto ? 340 : 180 } }
    function abre(o) { if (!abierto) vuelve = Window.window.activeFocusItem; d = o; error = ""; ocupado = false; codigo = o.codigo || ""; elegido = o.elige ? o.elige.v : null; abierto = true; forceActiveFocus(); const c = campos.itemAt(0); if (c) c.enfoca(); else { const b = botones.itemAt(o.foco !== undefined ? o.foco : botones.count - 1); if (b) b.forceActiveFocus() } }
    function cierra() { if (!abierto) return; abierto = false; ocupado = false; if (vuelve) vuelve.forceActiveFocus(); if (d.alCerrar) d.alCerrar() }
    function listo() { if (!abierto) return; abierto = false; ocupado = false; if (vuelve) vuelve.forceActiveFocus() }
    function datos() { const r = { elige: elegido }; for (let i = 0; i < campos.count; i++) r[d.campos[i].id] = campos.itemAt(i).text; return r }
    function falla(t) { ocupado = false; error = t; const c = campos.itemAt(campos.count - 1); if (c) c.enfoca() }
    function pulsa(i) { const b = d.botones[i]; if (!b || (ocupado && b.f)) return; if (!b.f) { cierra(); return } if (b.f(datos()) !== false) listo() }   // false = sigue abierto
    Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Escape) cierra(); else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Down) mueve(1); else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Up) mueve(-1); else if (e.key === Qt.Key_Right) mueve(1); else if (e.key === Qt.Key_Left) mueve(-1) }
    Keys.onShortcutOverride: e => e.accepted = e.key === Qt.Key_Escape
    function mueve(n) { const l = []; for (let i = 0; i < campos.count; i++) l.push(campos.itemAt(i).entrada); if (sel.visible) l.push(sel); for (let i = 0; i < botones.count; i++) l.push(botones.itemAt(i)); let a = l.findIndex(x => x.activeFocus); Tema.teclado = true; l[(a + n + l.length) % l.length].forceActiveFocus() }
    Rectangle { anchors.fill: parent; color: "black"; opacity: .6 * h.k; MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: if (!h.d.firme) h.cierra(); onWheel: w => {} } }
    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - height) / 2 + 22 * (1 - h.k); width: Math.min(parent.width - 40, 400); height: c.height + 44; radius: 26; color: Tema.flota; opacity: h.k
        MouseArea { anchors.fill: parent }
        Column { id: c; x: 24; y: 22; width: parent.width - 48; spacing: 14
            Text { width: parent.width; text: h.d.titulo || ""; color: Tema.texto; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; textFormat: Text.PlainText; maximumLineCount: 3; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 18; weight: Font.Medium } }
            Text { visible: text !== ""; width: parent.width; text: h.d.texto || ""; color: "#a8a8aa"; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 14 } }
            Text { visible: text !== ""; width: parent.width; text: h.codigo; color: Tema.texto; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 30; weight: Font.Medium } }
            Repeater { id: campos; model: h.d.campos || []; Campo { required property var modelData; required property int index; width: c.width; height: 44; pista: modelData.pista || ""; oculto: !!modelData.oculto; text: modelData.texto || ""; onAcepta: { if (index < campos.count - 1) campos.itemAt(index + 1).enfoca(); else h.pulsa(h.d.botones.length - 1) } onCambia: h.error = "" } }
            Rectangle { id: sel; visible: !!h.d.elige; width: parent.width; height: 44; radius: 13; color: Tema.campo; activeFocusOnTab: visible; border { width: activeFocus ? 2 : 0; color: Tema.desliza }
                function abre() { const o = h.d.elige; Window.window.elige_(sel, o.ops, o.ops.findIndex(x => x.v === h.elegido), v => h.elegido = v) }
                Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { e.accepted = true; abre() } }
                Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: h.d.elige ? h.d.elige.titulo : ""; color: Tema.texto; font { family: Tema.letra; pixelSize: 15 } } Simbolo { id: fl; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "unfold_more"; tam: 18; color: "#77777a" }
                Text { anchors { right: fl.left; rightMargin: 4; verticalCenter: parent.verticalCenter } text: { if (!h.d.elige) return ""; const o = h.d.elige.ops.find(x => x.v === h.elegido); return o ? o.t : "" } color: "#a8a8aa"; font { family: Tema.letra; pixelSize: 14 } } MouseArea { anchors.fill: parent; onClicked: sel.abre() } }
            Text { visible: text !== ""; width: parent.width; text: h.error; color: "#ff6b63"; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font { family: Tema.letra; pixelSize: 13 } }
            Item { width: parent.width; height: 42
                Row { anchors.bottom: parent.bottom; spacing: 10; Repeater { id: botones; model: h.d.botones || []; BotonP { required property var modelData; required property int index; width: (c.width - 10 * (botones.count - 1)) / botones.count; texto: h.ocupado && index === botones.count - 1 ? "Un momento…" : modelData.t; fondo: modelData.rojo ? "#7a201c" : modelData.azul ? Tema.azul : "#424245"; activo: !(h.ocupado && index === botones.count - 1); onToca: h.pulsa(index) } } } } } }
}
