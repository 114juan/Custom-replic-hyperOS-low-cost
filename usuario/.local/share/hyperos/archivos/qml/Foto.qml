// Una foto a su medida: aparece con la miniatura y se afina; se amplia hacia el puntero
import QtQuick
import QtQuick.Window
import "."
Item { id: f
    property var d: null; property bool actual: false; property real arriba: 0; property real abajo: 0; property int giro: 0; property real gira: giro; Behavior on gira { enabled: f.actual; Curva { dura: 380 } }
    readonly property bool lado: giro % 180 !== 0; readonly property bool lista: grande.status === Image.Ready; readonly property var q: lista ? grande : peq
    // tamano propio (sin girar); hasta tener la grande solo se sabe la proporcion
    readonly property real iw: Math.max(1, q.implicitWidth); readonly property real ih: Math.max(1, q.implicitHeight); readonly property bool chica: lista || Math.max(iw, ih) < 256
    function ajuste(l) { const w = l ? ih : iw, h = l ? iw : ih, e = Math.min(width / w, Math.max(40, height - arriba - abajo) / h); return chica ? Math.min(1, e) : e } readonly property real cabe: ajuste(lado)
    // al girar, el tamano pasa de una medida a la otra a la vez que el angulo
    readonly property real medio: { const a = Math.abs(gira) % 180 / 90; return a <= 1 ? a : 2 - a } readonly property real cabeG: ajuste(false) * (1 - medio) + ajuste(true) * medio
    onGiroChanged: if (meta > 1.01) amplia(1, width / 2, height / 2)
    readonly property real fw: iw * cabe; readonly property real fh: ih * cabe; readonly property bool ampliada: s > 1.01; readonly property real tope: Math.max(4, 3 / Math.max(.05, cabe))
    property real s: 1; property real ox: 0; property real oy: 0; property real s0: 1; property real ox0: 0; property real oy0: 0; property real ax: 0; property real ay: 0; property real meta: 1
    onDChanged: { quieta(); giro = 0 }
    function quieta() { az.stop(); s = meta = 1; ox = oy = 0 }
    function cota(x, y) { const w = (lado ? fh : fw) * s, h = (lado ? fw : fh) * s, a = Math.max(0, (w - width) / 2), b = Math.max(0, (h - height) / 2); ox = Math.max(-a, Math.min(a, x)); oy = Math.max(-b, Math.min(b, y)) }
    // el punto que queda bajo el puntero no se mueve
    function amplia(v, x, y) { const cy = (arriba - abajo) / 2; meta = Math.max(1, Math.min(tope, v)); s0 = s; ox0 = ox; oy0 = oy; ax = x - width / 2; ay = y - height / 2 - cy; az.to = meta; az.restart() }
    function lleva(x, y) { az.stop(); meta = s; cota(x, y) }
    onSChanged: if (az.running) { const r = s / s0; cota(ax - (ax - ox0) * r, ay - (ay - oy0) * r) }
    Curva { id: az; target: f; property: "s"; dura: 300 }
    Item { x: f.width / 2 + f.ox; y: f.height / 2 + (f.arriba - f.abajo) / 2 + f.oy; scale: f.s; rotation: f.gira
        Item { x: -width / 2; y: -height / 2; width: f.iw * f.cabeG; height: f.ih * f.cabeG
            Image { id: peq; anchors.fill: parent; asynchronous: true; source: f.d ? "image://mini/" + f.d.mini + "|p" : ""; sourceSize: Qt.size(256, 256); visible: grande.opacity < 1; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
            Image { id: grande; anchors.fill: parent; asynchronous: true; source: f.d ? "image://mini/" + f.d.mini + "|g" : ""; sourceSize: Qt.size(Screen.width, Screen.width); mipmap: true; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } }
            // al ampliar llega la de tamano completo
            Loader { anchors.fill: parent; active: f.actual && f.lista && f.meta > 1.3 && Math.max(f.iw, f.ih) >= Screen.width - 1; sourceComponent: Image { asynchronous: true; source: "image://mini/" + f.d.mini + "|g"; sourceSize: Qt.size(4096, 4096); opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } } }
            Loader { anchors.fill: parent; active: f.actual && f.d !== null && f.d.viva; sourceComponent: AnimatedImage { source: f.d.url; cache: false; visible: status === AnimatedImage.Ready } } } }
    Column { anchors.centerIn: parent; spacing: 12; visible: f.d !== null && grande.status === Image.Error; Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: "broken_image"; tam: 56; color: "#5c5c5f" } Text { text: "No se pudo leer esta imagen"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 14 } } }
}
