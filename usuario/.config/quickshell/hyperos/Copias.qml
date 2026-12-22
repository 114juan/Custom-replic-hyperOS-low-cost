// Portapapeles (Win+V): lo ultimo que se copio; clic o Intro = pegar en la ventana de antes. Vive solo en memoria
import Quickshell
import QtQuick
Item {
    id: v
    property bool activa: false; property bool vivo: false; signal fuera(); signal pega(int i); signal borra(int i); signal limpia(); signal emojis()
    anchors.fill: parent; visible: activa
    property var copias: []; property string filtro: ""; property real ahora: 0
    readonly property var lista: { const f = filtro.trim().toLowerCase(); return copias.map((c, i) => ({ id: c.id, img: c.img, texto: c.texto, t: c.t, i: i })).filter(c => !f || !c.img && c.texto.toLowerCase().includes(f)) }
    property bool yendo: false; Timer { id: barre; interval: (300 + Math.min(4, v.copias.length) * 40) * Tema.lento; onTriggered: { v.limpia(); v.yendo = false } }
    property int primera: 0   // la primera fila a la vista: por ella empieza la cascada
    function vacia() { if (yendo) return; primera = Math.max(0, ls.indexAt(10, ls.contentY + 8)); yendo = true; barre.restart() }
    function abre() { ahora = Date.now(); yendo = false; barre.stop(); busca.text = ""; ls.currentIndex = 0; ls.positionViewAtBeginning(); busca.forceActiveFocus() }
    function releva() { hoj.salta(1); cambio.va(1, 0); cam.viaja() }   // venia de los emojis: misma caja, solo cambia lo de dentro
    function cede() { hoj.salta(0) }
    readonly property real des: cambio.val; Resorte { id: cambio; z: 1; entra: .34; sale: .34; fin: .002 }
    function hace(t) { const m = Math.floor((ahora - t) / 60000); return m < 1 ? "ahora" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d" }
    readonly property real k: hoj.val; Resorte { id: hoj; meta: v.vivo ? 1 : 0; z: .95; entra: .38; sale: .24 }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: .28 * v.k; MouseArea { anchors.fill: parent; onClicked: v.fuera() } }
    Rectangle {
        id: caja; width: 580; height: 432; radius: 28; color: Tema.tarjeta; border.color: Tema.borde; x: (v.width - width) / 2; y: v.height - height - 96
        opacity: Math.min(1, v.k * 1.5); transformOrigin: Item.Bottom; scale: .9 + .1 * v.k; layer { enabled: v.k !== 1; smooth: true } transform: Translate { y: 26 * (1 - v.k) }
        MouseArea { anchors.fill: parent }
        Rectangle { id: campo; x: 18; y: 18; width: 436; height: 44; radius: 22; color: "#1a1a1b"; border { width: 1; color: busca.text ? Tema.azul : "transparent" }
            Simbolo { x: 15; anchors.verticalCenter: parent.verticalCenter; text: "search"; tam: 20; color: Tema.tenue }
            Text { visible: !busca.text; x: 49; anchors.verticalCenter: parent.verticalCenter; text: "Buscar en lo copiado"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 15 } }
            TextInput { id: busca; anchors { fill: parent; leftMargin: 46; rightMargin: 18 } verticalAlignment: TextInput.AlignVCenter; color: Tema.texto; cursorDelegate: Cursor {} font { family: Tema.letra; pixelSize: 15 } clip: true
                onTextChanged: { v.filtro = text; ls.currentIndex = 0; ls.positionViewAtBeginning() }
                Keys.onPressed: e => {
                    const n = v.lista.length, i = ls.currentIndex
                    if (e.key === Qt.Key_Escape) { if (text) text = ""; else v.fuera() }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (v.lista[i]) v.pega(v.lista[i].i) }
                    else if (e.key === Qt.Key_Delete && !text) { if (v.lista[i]) v.borra(v.lista[i].i) }
                    else if (e.key === Qt.Key_Tab) v.emojis()
                    else if (e.key === Qt.Key_Down) ls.currentIndex = Math.min(n - 1, i + 1)
                    else if (e.key === Qt.Key_Up) ls.currentIndex = Math.max(0, i - 1)
                    else return
                    e.accepted = true } } }
        Cambio { id: cam; x: 466; y: 18; cual: 1; onOtro: v.emojis() }
        ListView {
            id: ls; opacity: 1 - v.des; transform: Translate { x: 40 * v.des } x: 18; y: 74; width: 544; height: 296; spacing: 7; clip: true; cacheBuffer: 400; boundsBehavior: Flickable.DragOverBounds; flickDeceleration: 2600; maximumFlickVelocity: 5000; highlightMoveDuration: 0
            model: Modelo { lista: v.lista }
            displaced: Transition { Curva { property: "y"; duration: 420 } }
            remove: Transition { ParallelAnimation { NumberAnimation { property: "opacity"; to: 0; duration: 180 } Curva { property: "x"; to: 120; duration: 260 } } }
            delegate: Item { id: c; required property var modelData; required property int index; width: 544; height: modelData.img ? 92 : Math.min(74, tx.implicitHeight + 28)
                readonly property real ido: gi.val; Resorte { id: gi; meta: v.yendo ? 1 : 0; z: 1; entra: .26; retraso: Tema.turno(Math.max(0, c.index - v.primera)) * .7 } opacity: 1 - ido; transform: Translate { x: 120 * c.ido }
                Rectangle { id: fondo; anchors.fill: parent; radius: 18; color: c.index === ls.currentIndex ? "#38383b" : m.containsMouse ? "#323235" : "#2b2b2d"; Behavior on color { ColorAnimation { duration: 120 } } Hunde { id: h; zona: m; a: .98 } scale: h.val; layer { enabled: h.val !== 1; smooth: true }
                    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: e => e.button === Qt.MiddleButton ? v.borra(c.modelData.i) : v.pega(c.modelData.i) }
                    Text { id: tx; visible: !c.modelData.img; x: 18; y: 14; width: 420; text: c.modelData.img ? "" : c.modelData.texto.slice(0, 400).trim().replace(/\s*\n\s*/g, "\n"); textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: Tema.texto; font { family: Tema.letra; pixelSize: 15 } }
                    Image { visible: !!c.modelData.img; x: 14; y: 10; width: 200; height: 72; fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; asynchronous: true; sourceSize: Qt.size(400, 144); source: c.modelData.img ? "file://" + c.modelData.img : "" }
                    Text { visible: !quita.visible; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: v.hace(c.modelData.t); color: Tema.tenue; font { family: Tema.letra; pixelSize: 13 } }
                    Rectangle { id: quita; visible: m.containsMouse || mq.containsMouse; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 32; height: 32; radius: 16; color: mq.containsMouse ? Tema.rojo : "#4a4a4e"; Behavior on color { ColorAnimation { duration: 120 } } Hunde { id: hq; zona: mq; a: .86 } scale: hq.val; layer { enabled: hq.val !== 1; smooth: true }
                        Simbolo { anchors.centerIn: parent; text: "close"; tam: 18 }
                        MouseArea { id: mq; anchors { fill: parent; margins: -4 } hoverEnabled: true; onClicked: v.borra(c.modelData.i) } } } }
        }
        Column { visible: v.lista.length === 0; anchors.centerIn: ls; spacing: 8
            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: v.filtro ? "search_off" : "content_paste"; tam: 38; color: "#5a5a5e" }
            Text { text: v.filtro ? "Sin resultados" : "Lo que copies aparecerá aquí"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 14 } } }
        Item { visible: v.copias.length > 0 && !v.filtro; anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 10 } width: bt.width; height: 40
            Text { id: bt; anchors.verticalCenter: parent.verticalCenter; text: "Borrar todo"; color: mb.containsMouse ? "#5a9bff" : Tema.azul; font { family: Tema.letra; pixelSize: 15 } Hunde { id: hb; zona: mb; a: .94 } scale: hb.val; layer { enabled: hb.val !== 1; smooth: true } }
            MouseArea { id: mb; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: v.vacia() } }
        Text { visible: v.copias.length > 0; x: 28; anchors { bottom: parent.bottom; bottomMargin: 20 } text: "Intro: pegar   •   Supr: quitar   •   Tab: emojis"; color: "#6c6c70"; font { family: Tema.letra; pixelSize: 13 } }
    }
}
