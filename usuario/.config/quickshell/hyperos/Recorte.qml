// Recortar la pantalla (Win+Mayus+S): la imagen queda quieta; se arrastra una zona o se hace clic en una ventana
import QtQuick
Item {
    id: r
    property bool activa: false; property bool vivo: false; property var foto: null; property var sitios: []; signal fuera(); signal toma(rect z)
    anchors.fill: parent; visible: activa
    function abre() { arrastra = false; sobre = -1; ini = Qt.point(0, 0); teclas.forceActiveFocus() }
    readonly property real k: ent.val; Resorte { id: ent; meta: r.vivo ? 1 : 0; z: 1; entra: .3; sale: .22 }
    property bool arrastra: false; property point ini; property int sobre: -1
    function limita(x, m) { return Math.max(0, Math.min(m, x)) }
    function bajo(x, y) { return sitios.findIndex(s => x >= s[0] && x < s[0] + s[2] && y >= s[1] && y < s[1] + s[3]) }
    function de(s) { const x = limita(s[0], width), y = limita(s[1], height); return Qt.rect(x, y, limita(s[0] + s[2], width) - x, limita(s[1] + s[3], height) - y) }
    readonly property rect zona: {
        if (arrastra) { const x = limita(m.mouseX, width), y = limita(m.mouseY, height); return Qt.rect(Math.min(ini.x, x), Math.min(ini.y, y), Math.abs(x - ini.x), Math.abs(y - ini.y)) }
        return sobre >= 0 ? de(sitios[sobre]) : Qt.rect(0, 0, 0, 0)
    }
    // el recuadro va pegado al raton al arrastrar; de una ventana a otra se desliza
    component Lado: Resorte { vale: r.vivo && !r.arrastra && r.hubo; z: .98; entra: .26; fin: .2 }
    property bool hubo: false; onZonaChanged: Qt.callLater(() => { hubo = zona.width > 0 })
    readonly property bool marca: zona.width > 1 && zona.height > 1
    Lado { id: lx; meta: r.zona.x } Lado { id: ly; meta: r.zona.y } Lado { id: lw; meta: r.zona.width } Lado { id: lh; meta: r.zona.height }
    readonly property real x0: lx.val; readonly property real y0: ly.val; readonly property real w0: lw.val; readonly property real h0: lh.val
    // cuatro velos alrededor de la zona: nada de capas ni mascaras
    readonly property real velo: .5 * k
    Rectangle { color: "#000000"; opacity: r.velo; width: r.width; height: r.marca ? r.y0 : r.height }
    Rectangle { visible: r.marca; color: "#000000"; opacity: r.velo; y: r.y0 + r.h0; width: r.width; height: r.height - y }
    Rectangle { visible: r.marca; color: "#000000"; opacity: r.velo; y: r.y0; width: r.x0; height: r.h0 }
    Rectangle { visible: r.marca; color: "#000000"; opacity: r.velo; x: r.x0 + r.w0; y: r.y0; width: r.width - x; height: r.h0 }
    Rectangle { visible: r.marca; x: r.x0 - 2; y: r.y0 - 2; width: r.w0 + 4; height: r.h0 + 4; color: "transparent"; border { width: 2; color: r.arrastra ? "#ffffff" : Tema.azul } radius: r.arrastra ? 3 : 14; opacity: r.k }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.CrossCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: e => { if (pressed && !r.arrastra && Math.abs(e.x - r.ini.x) + Math.abs(e.y - r.ini.y) > 6) r.arrastra = true; if (!pressed) r.sobre = r.bajo(e.x, e.y) }
        onPressed: e => { if (e.button === Qt.RightButton) { r.fuera(); return } r.ini = Qt.point(e.x, e.y) }
        // se copia antes de soltar: r.zona cambia en cuanto deja de arrastrarse
        onReleased: e => { if (e.button === Qt.RightButton) return; const z = Qt.rect(Math.round(r.zona.x), Math.round(r.zona.y), Math.round(r.zona.width), Math.round(r.zona.height)); if (z.width >= 8 && z.height >= 8) r.toma(z); else r.arrastra = false } }
    Rectangle { visible: r.arrastra; opacity: r.k; width: med.width + 18; height: 24; radius: 12; color: "#d01c1c1e"; x: r.limita(r.x0 + r.w0 / 2 - width / 2, r.width - width); y: r.y0 + r.h0 + 34 < r.height ? r.y0 + r.h0 + 8 : r.y0 + r.h0 - 32
        Text { id: med; anchors.centerIn: parent; text: Math.round(r.zona.width) + " × " + Math.round(r.zona.height); color: Tema.texto; font { family: Tema.letra; pixelSize: 12 } } }
    Rectangle { id: ayuda; width: fila.width + 44; height: 44; radius: 22; color: "#f01c1c1e"; anchors.horizontalCenter: parent.horizontalCenter; y: 28 - 20 * (1 - r.k); opacity: r.arrastra ? 0 : r.k; Behavior on opacity { enabled: r.vivo && ent.val > .98; NumberAnimation { duration: 140 } }
        Row { id: fila; anchors.centerIn: parent; spacing: 18
            Repeater { model: [["crop", "Arrastra una zona"], ["select_window", "Clic en una ventana"], ["fullscreen", "Intro: toda la pantalla"]]
                Row { required property var modelData; spacing: 7; Simbolo { text: parent.modelData[0]; tam: 19; color: Tema.azul } Text { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; color: Tema.texto; font { family: Tema.letra; pixelSize: 14 } } } } } }
    Item { id: teclas; focus: true; Keys.onPressed: e => { if (e.key === Qt.Key_Escape) r.fuera(); else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) r.toma(Qt.rect(0, 0, r.width, r.height)); else return; e.accepted = true } }
}
