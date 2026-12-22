// Dibujo del dock: d = 1 es el dock, d = 0 es la linea gris de gestos (458x5, medida en la tablet)
import Quickshell
import QtQuick
Item {
    id: dv
    property real d: 1; property var apps: []; property var abiertas: ({}); property string actual: ""; property real extra: 1; property var globos: ({})
    signal toca(var app, real x, real y, int boton); signal cajon(); property bool fondo: false; property bool flecha: true; property bool menu: false   // fondo: hay una ventana debajo
    // centro del icono de una app (o de la linea si no esta o el dock va escondido): de ahi sale al abrirla con el teclado
    function centro(id, fuera) { const i = apps.findIndex(a => a.id === id), n = apps.length; return !fuera ? [width / 2, height - 9] : i < 0 ? [width / 2, height - 49] : [(width - 2 - 57 * n) / 2 + 36 + 57 * i, height - 49] }
    readonly property real cajaW: ancho_.val; Resorte { id: ancho_; meta: fila.width + 34; z: 1; entra: .42; fin: .2; vale: dv.d > .5 } readonly property real cajaH: 62
    Rectangle { id: linea; width: 458; height: 5; radius: 2.5; x: (dv.width - width) / 2; y: dv.height - 11; color: "#a8a8a8"; opacity: dv.extra }
    Rectangle {
        id: caja; visible: dv.d > .004; opacity: dv.extra; color: "#a4a4a4"
        width: 458 + (dv.cajaW - 458) * dv.d; height: 5 + (dv.cajaH - 5) * dv.d; radius: Math.min(height / 2, 21)
        x: (dv.width - width) / 2; y: (dv.height - 11) + (dv.height - 18 - dv.cajaH - dv.height + 11) * dv.d
    }
    // la flechita de la tablet: abre el cajon
    Item { id: fl; anchors.horizontalCenter: parent.horizontalCenter; width: 64; height: 26; y: caja.y - 27 + 10 * (1 - dv.d); opacity: dv.flecha ? dv.extra * Math.max(0, dv.d * 3 - 2) : 0; visible: opacity > .01
        Rectangle { anchors.centerIn: parent; width: 38; height: 20; radius: 10; color: "#1c1c1e"; opacity: dv.fondo ? .8 : mf.containsMouse ? .5 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
        Simbolo { anchors.centerIn: parent; text: "keyboard_arrow_up"; tam: 24; Resorte { id: su; meta: mf.containsMouse ? 1 : 0; z: 1; entra: .3 } anchors.verticalCenterOffset: -2 * su.val; Hunde { id: hf; zona: mf; a: .84 } scale: hf.val; layer { enabled: hf.val !== 1; smooth: true } }
        MouseArea { id: mf; anchors.fill: parent; hoverEnabled: true; onClicked: dv.cajon() } }
    Row {
        id: fila; spacing: 11; visible: opacity > .01; opacity: dv.extra * Math.max(0, Math.min(1, dv.d * 2 - 1)); scale: .7 + .3 * dv.d
        x: Math.round((dv.width - width) / 2); y: dv.d === 1 ? Math.round(caja.y + (caja.height - height) / 2) : caja.y + (caja.height - height) / 2
        Rectangle { width: 2; height: 38; radius: 1; color: "#c6c6c6"; anchors.verticalCenter: parent.verticalCenter }
        // la app nueva se funde en el hueco de la que se va; las demas no se mueven (o se deslizan, si cambia el numero)
        ListView { width: Math.max(0, count * 57 - 11); height: 46; orientation: ListView.Horizontal; spacing: 11; interactive: false; model: Modelo { lista: dv.apps }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 240 } Curva { property: "scale"; from: .6; to: 1; duration: 420 } }
            remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 180 } Curva { property: "scale"; to: .6; duration: 260 } }
            displaced: Transition { Curva { property: "x"; duration: 420 } NumberAnimation { property: "opacity"; to: 1; duration: 160 } Curva { property: "scale"; to: 1; duration: 260 } }
            delegate: Item { id: it; required property var modelData; width: 46; height: 46; readonly property bool esta: dv.abiertas[it.modelData.id] === true
                Suave { id: alza; meta: m.containsMouse && !m.pressed ? 1 : 0; dur: .24; durBaja: .32 }   // con el raton encima se levanta un poco
                Dibujo { y: -4 * alza.val; width: 46; height: 46; lado: 46; nombre: it.modelData.icon; Resorte { id: dp; meta: m.pressed ? .9 : 1; z: .99; entra: .3; sale: .15 } scale: dp.val; layer { enabled: dp.val !== 1; smooth: true } }
                Globo { n: dv.globos[it.modelData.id] || 0; tam: 17; anchors { right: parent.right; top: parent.top; margins: -5 } }
                Rectangle { opacity: it.esta ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 240 } } anchors.horizontalCenter: parent.horizontalCenter; y: 48; height: 3; radius: 1.5; width: !it.esta ? 1 : dv.actual === it.modelData.id ? 12 : 4; color: dv.actual === it.modelData.id ? Tema.azul : "#3c3c3c"; Behavior on color { ColorAnimation { duration: 240 } } Behavior on width { Curva { duration: 360 } } }
                MouseArea { id: m; hoverEnabled: true; anchors { fill: parent; margins: -5; bottomMargin: -8 } acceptedButtons: Qt.LeftButton | Qt.MiddleButton | (dv.menu ? Qt.RightButton : 0); function da(b) { const p = it.mapToItem(dv, 23, 23); dv.toca(it.modelData, p.x, p.y, b) } onClicked: e => da(e.button); onPressAndHold: e => { if (dv.menu && e.button === Qt.LeftButton) da(Qt.RightButton); else e.accepted = false } } } }
    }
}
