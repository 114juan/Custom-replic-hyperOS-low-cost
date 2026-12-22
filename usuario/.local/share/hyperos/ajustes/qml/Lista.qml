// Columna izquierda: titulo grande que se recoge, buscador y secciones
import QtQuick
import Hyper
import "."
import "Indice.js" as I
FocusScope { id: l
    property string actual; property var hallado: campo.text.trim() ? I.busca(campo.text, Sis.llano) : []; readonly property bool buscando: campo.text.trim() !== ""; property int cur: 0; signal va(string ruta, string clave); signal entra()
    property alias campo: campo; property alias rollo: r
    function enfocaBusca() { campo.enfoca() }
    function limpia() { if (campo.text === "") return false; campo.text = ""; cur = 0; r.lleva(0, false); return true }
    function sube(n) { if (buscando) { cur = Math.max(0, Math.min(hallado.length - 1, cur + n)); const x = res.itemAt(cur); if (x) r.muestra(x) } else { const i = Math.max(0, Math.min(I.orden.length - 1, I.orden.indexOf(pend || actual) + n)); pend = I.orden[i]; despacio.restart(); enfocada() } }
    property string pend: ""; Timer { id: despacio; interval: 120; onTriggered: { const p = l.pend; l.pend = ""; if (p !== l.actual) l.va(p, "") } }   // recorrer la lista con la flecha pulsada no carga cada pagina
    function enfocada() { for (let g = 0; g < gs.count; g++) { const c = gs.itemAt(g); for (const f of c.cuerpo.children) if (f.ruta === (pend || actual)) { r.muestra(f); return } } }
    function acepta() { if (!buscando) { entra(); return } const h = hallado[cur]; if (h) va(h.ruta, h.clave) }
    component FilaL: Item { id: f; property string ruta; property string t; property string s; property string g; property string c; property bool puesta: false; property bool foco: false; signal toca()
        readonly property bool pri: y < 1; readonly property bool ult: parent ? y + height > parent.height - 1 : true; width: parent ? parent.width : 0; height: Math.max(Tema.fila, tx.height + 25)
        Cuadro { x: 14; anchors.verticalCenter: parent.verticalCenter; glifo: f.g; color: f.c }
        Column { id: tx; anchors { left: parent.left; leftMargin: 53; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 0
            Text { width: parent.width; text: f.t; color: Tema.texto; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 16 } }
            Text { visible: f.s !== ""; width: parent.width; text: f.s; color: "#969696"; elide: Text.ElideRight; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 13 } } }
        Rectangle { anchors.fill: parent; topLeftRadius: f.pri ? Tema.radio : 0; topRightRadius: topLeftRadius; bottomLeftRadius: f.ult ? Tema.radio : 0; bottomRightRadius: bottomLeftRadius; color: "white"; opacity: f.puesta ? .12 : m.pressed ? .1 : m.containsMouse ? .035 : 0; Behavior on opacity { Curva { dura: m.pressed || f.puesta ? 120 : 220 } } }
        Rectangle { visible: f.foco && Tema.teclado; anchors { fill: parent; margins: 1 } topLeftRadius: f.pri ? Tema.radio : 0; topRightRadius: topLeftRadius; bottomLeftRadius: f.ult ? Tema.radio : 0; bottomRightRadius: bottomLeftRadius; color: "transparent"; border { width: 2; color: Tema.desliza } }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onPressed: { Tema.teclado = false; teclas.forceActiveFocus() } onClicked: f.toca() } }
    Item { id: teclas; focus: true }
    Rollo { id: r; techo: 50; anchors { fill: parent; topMargin: 0 } contentHeight: 150 + (l.buscando ? cr.height : cg.height) + 18
        Text { x: 24; y: 50; text: "Ajustes"; color: Tema.texto; font { family: Tema.letra; pixelSize: 29 } opacity: 1 - Math.min(1, r.contentY / 34) }
        Campo { id: campo; x: 17; y: 101; width: parent.width - 33; icono: "search"; pista: "Buscar ajustes"; entrada.activeFocusOnTab: false; onAcepta: l.acepta(); onCambia: { l.cur = 0; r.lleva(0, false) } }
        Column { id: cg; visible: !l.buscando; x: 17; y: 150; width: parent.width - 33; spacing: Tema.hueco
            Repeater { id: gs; model: I.grupos.length
                Tarjeta { id: tg; required property int index; suelta: true; Repeater { model: I.grupos[tg.index]
                    FilaL { required property string modelData; readonly property var d: I.sec[modelData]; ruta: modelData; t: d.t; g: d.g; c: d.c; puesta: l.pend ? l.pend === ruta : l.actual === ruta; foco: puesta && teclas.activeFocus; s: ruta === "wifi" ? Red.resumen : ruta === "bluetooth" ? Bt.resumen : ""; onToca: l.va(ruta, "") } } } } }
        Column { id: cr; visible: l.buscando; x: 17; y: 150; width: parent.width - 33
            Tarjeta { suelta: true; visible: l.hallado.length > 0; Repeater { id: res; model: l.hallado.length
                FilaL { required property int index; readonly property var d: l.hallado[index] || ({ ruta: "wifi", t: "", s: "" }); readonly property var q: I.sec[d.ruta.split("/")[0]]; t: d.t; s: d.s; g: q.g; c: q.c; puesta: index === l.cur; onToca: { l.cur = index; l.va(d.ruta, d.clave) } } } }
            Text { visible: l.hallado.length === 0; width: parent.width; topPadding: 26; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: "No hay ajustes con ese nombre"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 14 } } } }
    // al bajar, el titulo se queda pequeño arriba
    Rectangle { width: parent.width; height: 50; color: Tema.fondo; opacity: Math.max(0, Math.min(1, (r.contentY - 26) / 22)); visible: opacity > 0; Text { anchors.centerIn: parent; text: "Ajustes"; color: Tema.texto; font { family: Tema.letra; pixelSize: 18; weight: Font.Medium } } }
}
