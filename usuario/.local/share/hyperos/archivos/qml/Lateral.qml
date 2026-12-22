// Barra lateral: solo lugares, tipos de archivo y discos
import QtQuick
import Hyper
import "."
Item { id: l
    property string modo; property string ruta; property bool abierta: true; property int apuntado: -1; property bool lista: Motor.ajuste("explorar", true); signal va(string modo, string ruta); signal menu(real x, real y); signal suelta(var urls, string ruta); signal expulsa(string id, string nombre)
    readonly property var lug: Motor.lugares; readonly property var dis: Motor.discos
    readonly property int actual: { let m = -1, n = -1; for (let i = 0; i < lug.length; i++) { const x = lug[i]; if (x.modo !== modo) continue; if (modo !== "carpeta") return i; if ((ruta === x.ruta || ruta.startsWith(x.ruta + "/")) && x.ruta.length > n) { m = i; n = x.ruta.length } } for (let i = 0; i < dis.length; i++) { const r = dis[i].ruta; if (modo === "carpeta" && r && (ruta === r || ruta.startsWith(r === "/" ? "/" : r + "/")) && r.length > n) { m = 100 + i; n = r.length } } return m }
    function itemDe(i) { return i >= 100 ? discos.itemAt(i - 100) : i < 2 ? arriba.itemAt(i) : abajo.itemAt(i - 2) }
    component Fila: Item { id: f; property string nombre; property string glifo; property string color_; property int n; property bool puesta: l.actual === n; property bool sueltaAqui: false; property string expulsaId: ""; property bool apagado: false; signal toca()
        width: parent ? parent.width : 0; height: 41
        Rectangle { anchors { fill: parent; leftMargin: 10; rightMargin: 10; topMargin: 1; bottomMargin: 1 } radius: 13; color: f.sueltaAqui && za.containsDrag ? Tema.azul : "white"; opacity: f.sueltaAqui && za.containsDrag ? .5 : m.pressed ? .1 : m.containsMouse && !f.puesta ? .05 : 0; Behavior on opacity { Curva { dura: 180 } } }
        Image { visible: f.color_ !== ""; x: 20; anchors.verticalCenter: parent.verticalCenter; width: 25; height: 25; sourceSize: Qt.size(25, 25); source: f.color_ ? "image://ico/cuadro." + f.color_.slice(1) + "." + f.glifo : ""; opacity: f.apagado ? .45 : 1; scale: f.n === l.gn ? 1 + .2 * l.gg : f.sueltaAqui && za.containsDrag ? 1.12 : 1; Behavior on scale { enabled: f.n !== l.gn; Curva { dura: 200 } } smooth: true }
        Simbolo { visible: f.color_ === ""; x: 20; width: 25; anchors.verticalCenter: parent.verticalCenter; text: f.glifo; tam: 25; lleno: f.glifo === "schedule"; color: "#dcdcdc"; scale: f.n === l.gn ? 1 + .2 * l.gg : 1 }
        Text { anchors { left: parent.left; leftMargin: 57; right: parent.right; rightMargin: f.expulsaId ? 46 : 16; verticalCenter: parent.verticalCenter } text: f.nombre; color: f.apagado ? Tema.tenue : Tema.texto; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 15 } }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: f.toca() }
        Boton { visible: f.expulsaId !== ""; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: 30; height: 30; tam: 18; icono: "eject"; ayuda: "Expulsar"; onToca: l.expulsa(f.expulsaId, f.nombre) }
        DropArea { id: za; anchors.fill: parent; enabled: f.sueltaAqui; keys: ["text/uri-list"]; onDropped: d => { d.accept(Qt.CopyAction); l.suelta(d.urls, l.rutaDe(f.n)) } } }
    // la papelera asiente cuando algo cae en ella, y Favoritos cuando se le anade algo
    property int gn: -1; property real gg: 0; FrameAnimation { id: asi; property real t: 0; running: false; onTriggered: { t += Math.max(1, Math.min(2, Math.round(frameTime * 60))) / 60 / Tema.lento; if (t >= .5) { l.gg = 0; l.gn = -1; running = false } else l.gg = Math.pow(Math.sin(Math.PI * Math.pow(t / .5, .7)), 2) } }
    function asiente(modo) { for (let i = 0; i < lug.length; i++) if (lug[i].modo === modo) { gn = i; asi.t = 0; asi.running = true; return } }
    function rutaDe(i) { return i >= 100 ? dis[i - 100].ruta : lug[i].modo === "papelera" ? "papelera:" : lug[i].ruta }
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Tema.linea }
    Item { id: cab; width: parent.width; height: 56
        Boton { x: 13; anchors.verticalCenter: parent.verticalCenter; icono: "left_panel_close"; ayuda: "Ocultar (F9)"; onToca: l.abierta = false }
        Boton { anchors { right: parent.right; rightMargin: 13; verticalCenter: parent.verticalCenter } icono: "more_vert"; onToca: { const p = mapToItem(null, 0, height); l.menu(p.x, p.y) } } }
    Flickable { id: fl; anchors { top: cab.bottom; bottom: pie.top; left: parent.left; right: parent.right } contentHeight: col.height + 8; clip: true; boundsBehavior: Flickable.StopAtBounds; interactive: contentHeight > height
        // la seleccion es una sola pieza que se desliza
        Rectangle { id: pildora; readonly property Item o: { l.lug; l.dis; l.lista; col.height; return l.actual >= 0 ? l.itemDe(l.actual) : null } readonly property bool hay: o !== null && o.visible && (l.actual < 2 || l.lista || l.actual >= 100)
            x: 10; width: parent.width - 20; height: 39; radius: 13; color: Tema.sel; opacity: hay ? 1 : 0; Behavior on opacity { Curva { dura: 200 } } y: o ? o.parent.y + (o.parent.parent === col ? 0 : o.parent.parent.y) + o.y + 1 : 0; Behavior on y { enabled: pildora.opacity > .5; Curva { dura: 360 } } }
        Column { id: col; width: parent.width
            Column { width: parent.width; Repeater { id: arriba; model: l.lug.slice(0, 2); Fila { required property var modelData; required property int index; n: index; nombre: modelData.nombre; glifo: modelData.glifo; onToca: l.va(modelData.modo, modelData.ruta) } } }
            Item { width: parent.width; height: 17; Rectangle { anchors.centerIn: parent; width: parent.width - 34; height: 1; color: "#202022" } }
            Item { width: parent.width; height: 32; Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: "Explorar"; color: "#7d7d80"; font { family: Tema.letra; pixelSize: 13 } }
                Simbolo { anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter } text: "keyboard_arrow_up"; tam: 20; color: "#7d7d80"; rotation: l.lista ? 0 : 180; Behavior on rotation { Curva { dura: 300 } } }
                MouseArea { anchors.fill: parent; onClicked: { l.lista = !l.lista; Motor.guarda("explorar", l.lista) } } }
            Item { width: parent.width; height: l.lista ? cAbajo.height : 0; clip: height < cAbajo.height; Behavior on height { Curva { dura: 340 } }
                Column { id: cAbajo; width: parent.width; Repeater { id: abajo; model: l.lug.slice(2); Fila { required property var modelData; required property int index; n: index + 2; nombre: modelData.nombre; glifo: modelData.glifo; color_: modelData.color; sueltaAqui: modelData.ruta !== "" || modelData.modo === "papelera"; onToca: l.va(modelData.modo, modelData.ruta) } } } }
            Item { width: parent.width; height: 32; Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: "Discos"; color: "#7d7d80"; font { family: Tema.letra; pixelSize: 13 } } }
            Column { width: parent.width; Repeater { id: discos; model: l.dis; Fila { required property var modelData; required property int index; n: 100 + index; nombre: modelData.nombre; glifo: modelData.glifo; color_: "#5b6b80"; apagado: !modelData.montado; sueltaAqui: modelData.montado && modelData.ruta !== "/"; expulsaId: modelData.expulsable ? modelData.id : ""; onToca: modelData.montado ? l.va("carpeta", modelData.ruta) : Motor.montar(modelData.id) } } } } }
    // espacio libre
    Item { id: pie; anchors { bottom: parent.bottom; left: parent.left; right: parent.right } height: 58; property var e: Motor.espacio(l.modo === "carpeta" ? l.ruta : ""); Connections { target: Motor; function onArchivosCambiados() { pie.e = Motor.espacio(l.modo === "carpeta" ? l.ruta : "") } }
        Text { x: 20; y: 12; text: pie.e.detalle; color: Tema.tenue; font { family: Tema.letra; pixelSize: 12 } }
        Rectangle { x: 20; y: 36; width: parent.width - 40; height: 5; radius: 2.5; color: "#222224"; Rectangle { height: 5; radius: 2.5; width: parent.width * Math.max(.02, pie.e.total ? 1 - pie.e.libre / pie.e.total : 0); color: pie.e.libre / pie.e.total < .1 ? Tema.rojo : "#ffc107"; Behavior on width { Curva { dura: 500 } } } } }
}
