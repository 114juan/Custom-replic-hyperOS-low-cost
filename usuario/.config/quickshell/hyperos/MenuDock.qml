// Clic derecho (o pulsacion larga) en un icono del dock: sus ventanas, sus acciones y cerrar
import QtQuick
import "."
Item {
    id: v
    property bool activa: false; property bool vivo: false; property var app: null; property var ventanas: []; property var nombre: null; property real px: 0; property real py: 0
    signal fuera(); signal nueva(); signal accion(var a); signal trae(var w); signal cierra(var ws)
    anchors.fill: parent; visible: activa
    readonly property var textos: ({ "new-window": "Nueva ventana", "new-private-window": "Nueva ventana privada", "open-profile-manager": "Perfiles" })
    property var filas: []; property int sel: -1; readonly property int fh: 44
    function arma() {
        const l = [], n = ventanas.length, sola = app.id === "hyper-ajustes"
        if (n > 1) { ventanas.slice(0, 5).forEach(w => l.push({ s: "web_asset", t: nombre(w), f: () => v.trae(w) })); l[l.length - 1].raya = true }
        if (!n || !sola) l.push({ s: n ? "add" : "open_in_new", t: n ? "Nueva ventana" : "Abrir", f: () => v.nueva() })
        for (const a of app.actions) if (a.id !== "new-window" && l.length < 9) l.push({ s: /priv|incog/i.test(a.id) ? "visibility_off" : /pref|sett/i.test(a.id) ? "settings" : "chevron_right", t: /[áéíóúñ]| del? /i.test(a.name) ? a.name : textos[a.id] || a.name, f: () => v.accion(a) })
        if (n) l.push({ s: "close", t: n > 1 ? "Cerrar las " + n + " ventanas" : "Cerrar", f: () => v.cierra(ventanas) })
        filas = l; sel = -1
    }
    function abre() { arma(); forceActiveFocus() }
    function elige(i) { if (vivo && filas[i]) filas[i].f() }
    Keys.onPressed: e => { const n = filas.length; e.accepted = true
        if (e.key === Qt.Key_Escape) v.fuera(); else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) sel = (sel + 1) % n; else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) sel = sel < 1 ? n - 1 : sel - 1
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) elige(sel) }
    readonly property real k: ab.val; Suave { id: ab; meta: v.vivo ? 1 : 0; dur: .3; durBaja: .18 }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: v.fuera() }
    Rectangle {
        id: caja; readonly property int raya: v.filas.some(f => f.raya) ? 9 : 0
        width: 272; height: v.filas.length * v.fh + 16 + raya; radius: 22; color: Tema.tarjeta; border.color: Tema.borde
        x: Math.round(Math.max(10, Math.min(v.width - width - 10, v.px - width / 2))); y: Math.round(v.py - 37 - height)
        opacity: Math.min(1, v.k * 1.6); layer { enabled: v.k !== 1; smooth: true } transform: Scale { origin.x: v.px - caja.x; origin.y: caja.height + 12; xScale: .86 + .14 * v.k; yScale: xScale }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton }
        Column { x: 8; y: 8; width: parent.width - 16
            Repeater { model: v.filas
                Item { id: f; required property var modelData; required property int index; width: parent.width; height: v.fh + (modelData.raya ? 9 : 0)
                    Rectangle { width: parent.width; height: v.fh; radius: 14; color: "#ffffff"; opacity: m.pressed ? .14 : v.sel === f.index ? .08 : 0; Behavior on opacity { NumberAnimation { duration: 110 } } }
                    Simbolo { x: 13; y: (v.fh - height) / 2; text: f.modelData.s; tam: 20; color: Tema.tenue }
                    Text { x: 46; width: parent.width - 58; height: v.fh; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: f.modelData.t; textFormat: Text.PlainText; color: Tema.texto; font { family: Tema.letra; pixelSize: 15 } }
                    Rectangle { visible: f.modelData.raya === true; x: 12; width: parent.width - 24; height: 1; y: v.fh + 4; color: Tema.borde }
                    MouseArea { id: m; width: parent.width; height: v.fh; hoverEnabled: true; onContainsMouseChanged: if (containsMouse) v.sel = f.index; else if (v.sel === f.index) v.sel = -1; onClicked: v.elige(f.index) } } } }
    }
}
