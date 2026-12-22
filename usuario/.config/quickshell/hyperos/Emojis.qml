// Selector de emojis (Win+punto): busca en español y escribe el elegido en la ventana de antes
import Quickshell
import Quickshell.Io
import QtQuick
Item {
    id: v
    property bool activa: false; property bool vivo: false; signal fuera(); signal elige(string e); signal copias()
    anchors.fill: parent; visible: activa
    property var datos: []; property string filtro: ""; property int cat: 0; property int lado: 1
    readonly property var cats: ["schedule", "mood", "waving_hand", "pets", "restaurant", "flight", "sports_soccer", "lightbulb", "favorite", "flag"]
    readonly property string sinTilde: filtro.trim().toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
    readonly property var lista: {
        if (sinTilde) { const f = sinTilde, r = []; for (const g of datos) for (const e of g) { const n = e[3], i = n.indexOf(f); if (i === 0 || i > 0 && " " === n[i - 1]) r.push([i === 0 ? 0 : i < e[1].length ? 1 : 2, e]) } return r.sort((a, b) => a[0] - b[0]).slice(0, 120).map(x => x[1]) }
        return cat === 0 ? mem.recientes : datos[cat - 1] || []
    }
    FileView { id: arch; path: Quickshell.env("HOME") + "/.local/state/hyperos/emojis.json"; blockLoading: true; printErrors: false; JsonAdapter { id: mem; property var recientes: [] } }
    FileView { id: fuente; blockLoading: true; printErrors: false }
    function carga() { if (datos.length) return; fuente.path = Quickshell.env("HOME") + "/.local/share/hyperos/emojis.json"; datos = JSON.parse(fuente.text() || "[]"); if (cat === 0 && !mem.recientes.length) cat = 1 }
    property bool libre: true
    Timer { id: pre; interval: 9000; running: true; onTriggered: if (v.libre) v.carga(); else { interval = 2000; restart() } }   // con el panel en reposo: son unos 70 ms y se notarian en medio de una animacion
    function abre() {
        carga()
        busca.text = ""; cambio.salta(0); cat = mem.recientes.length ? 0 : 1; rejilla.currentIndex = 0; rejilla.positionViewAtBeginning(); busca.forceActiveFocus()
    }
    function releva() { hoj.salta(1); lado = -1; cambio.va(1, 0); cam.viaja() }   // venia del portapapeles: misma caja, solo cambia lo de dentro
    function cede() { hoj.salta(0) }
    function pon(i) { if (i === cat && !filtro) return; lado = i >= cat ? 1 : -1; busca.text = ""; cat = i; rejilla.currentIndex = 0; rejilla.positionViewAtBeginning(); cambio.va(1, 0) }
    function toma(e) { if (!e) return; mem.recientes = [e].concat(mem.recientes.filter(x => x[0] !== e[0])).slice(0, 40); arch.writeAdapter(); elige(e[0]); fuera() }
    readonly property real k: hoj.val; Resorte { id: hoj; meta: v.vivo ? 1 : 0; z: .95; entra: .38; sale: .24 }
    readonly property real des: cambio.val; Resorte { id: cambio; z: 1; entra: .34; sale: .34; fin: .002 }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: .28 * v.k; MouseArea { anchors.fill: parent; onClicked: v.fuera() } }
    Rectangle {
        id: caja; width: 580; height: 432; radius: 28; color: Tema.tarjeta; border.color: Tema.borde; x: (v.width - width) / 2; y: v.height - height - 96
        opacity: Math.min(1, v.k * 1.5); transformOrigin: Item.Bottom; scale: .9 + .1 * v.k; layer { enabled: v.k !== 1; smooth: true } transform: Translate { y: 26 * (1 - v.k) }
        MouseArea { anchors.fill: parent }
        Cambio { id: cam; x: 466; y: 18; cual: 0; onOtro: v.copias() }
        Rectangle { id: campo; x: 18; y: 18; width: 436; height: 44; radius: 22; color: "#1a1a1b"; border { width: 1; color: busca.text ? Tema.azul : "transparent" }
            Simbolo { x: 15; anchors.verticalCenter: parent.verticalCenter; text: "search"; tam: 20; color: Tema.tenue }
            Text { visible: !busca.text; x: 49; anchors.verticalCenter: parent.verticalCenter; text: "Buscar emoji"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 15 } }
            TextInput { id: busca; anchors { fill: parent; leftMargin: 46; rightMargin: 18 } verticalAlignment: TextInput.AlignVCenter; color: Tema.texto; cursorDelegate: Cursor {} font { family: Tema.letra; pixelSize: 15 } clip: true
                onTextChanged: { v.filtro = text; rejilla.currentIndex = 0; rejilla.positionViewAtBeginning() }
                Keys.onPressed: e => {
                    const n = v.lista.length; let i = rejilla.currentIndex
                    if (e.key === Qt.Key_Escape) { if (text) text = ""; else v.fuera(); e.accepted = true; return }
                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { v.toma(v.lista[i]); e.accepted = true; return }
                    if (e.key === Qt.Key_Tab) { v.pon((v.cat + 1) % v.cats.length); e.accepted = true; return }
                    if (e.key === Qt.Key_Backtab) { v.pon((v.cat + v.cats.length - 1) % v.cats.length); e.accepted = true; return }
                    if (e.key === Qt.Key_Down) i += 10; else if (e.key === Qt.Key_Up) i -= 10; else if (e.key === Qt.Key_Right) i++; else if (e.key === Qt.Key_Left) i--; else return
                    rejilla.currentIndex = Math.max(0, Math.min(n - 1, i)); e.accepted = true } } }
        GridView {
            id: rejilla; x: 20; y: 74; width: 540; height: 266; cellWidth: 54; cellHeight: 53; clip: true; cacheBuffer: 300; reuseItems: true; boundsBehavior: Flickable.DragOverBounds; flickDeceleration: 2600; maximumFlickVelocity: 5000
            opacity: 1 - v.des; transform: Translate { x: 40 * v.lado * v.des }
            model: v.lista
            delegate: Item { id: c; required property var modelData; required property int index; width: 54; height: 53
                Rectangle { anchors.centerIn: parent; width: 48; height: 48; radius: 14; color: "#ffffff"; opacity: c.index === rejilla.currentIndex ? .12 : m.containsMouse ? .07 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
                Text { anchors.centerIn: parent; text: c.modelData[0]; font { family: "Noto Color Emoji"; pixelSize: 29 } Hunde { id: h; zona: m; a: .82 } scale: h.val; layer { enabled: h.val !== 1; smooth: true } }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: v.toma(c.modelData) } }
        }
        Column { visible: v.lista.length === 0; anchors.centerIn: rejilla; spacing: 8
            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: v.filtro ? "search_off" : "schedule"; tam: 38; color: "#5a5a5e" }
            Text { text: v.filtro ? "Sin resultados" : "Aún no has usado ninguno"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 14 } } }
        // nombre del marcado y categorias
        Text { x: 28; y: 348; width: 524; elide: Text.ElideRight; color: Tema.tenue; font { family: Tema.letra; pixelSize: 13 } text: v.lista[rejilla.currentIndex] ? v.lista[rejilla.currentIndex][1] : "" }
        Row { id: pes; x: 20; y: 374; Repeater { model: v.cats
            Item { required property var modelData; required property int index; width: 54; height: 44
                Simbolo { anchors.centerIn: parent; text: parent.modelData; tam: 23; lleno: v.cat === parent.index && !v.filtro; color: v.cat === parent.index && !v.filtro ? Tema.azul : mc.containsMouse ? Tema.texto : "#8f8f94"; Hunde { id: hc; zona: mc; a: .84 } scale: hc.val; layer { enabled: hc.val !== 1; smooth: true } Behavior on color { ColorAnimation { duration: 180 } } }
                MouseArea { id: mc; anchors.fill: parent; hoverEnabled: true; onClicked: v.pon(parent.index) } } } }
        Rectangle { Resorte { id: rx; meta: v.cat * 54 + 27; vale: v.vivo && hoj.val > .5; z: .95; entra: .34; fin: .05 } x: pes.x + rx.val - 9; y: 418; width: 18; height: 3; radius: 1.5; color: Tema.azul; opacity: v.filtro ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 160 } } }
    }
}
