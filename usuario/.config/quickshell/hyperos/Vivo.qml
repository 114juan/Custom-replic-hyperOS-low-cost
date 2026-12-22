// Simbolo que cuenta lo que acaba de pasar con un gesto corto. En reposo es letra normal (nitida y sin gasto); solo mientras
// se mueve pasa a ser una imagen. Gestos: campana, gira, vuela, late, encuadra, mece, tacha, salta, sube, sale, vuelta, cierra (el candado: sube el arco y baja de golpe)
import QtQuick
Item {
    id: v
    property string icono; property string otro: ""   // otro = el mismo dibujo tachado: la raya se traza en vez de cambiar de golpe
    property bool tachado: false; property string gesto: ""; property real tam: 27; property bool lleno: true; property color color: Tema.texto; property real durada: 0; property bool busca: false; property bool muda: false   // muda: al cambiar de icono, uno se funde en el otro. busca: Wi-Fi encendido y todavia sin red
    readonly property bool mueve: g.running || ra.running || cf.running
    property string previo: ""; property string ahora: icono; Suave { id: cf; dur: .26; val: 1; meta: 1 }
    onIconoChanged: { previo = ahora; ahora = icono; if (muda && visible && previo !== "") cf.va(0, 1) }
    function haz() { if (!visible || gesto === "") return; g.t = 0; g.p = 0; g.running = true }
    width: tam; height: tam
    readonly property real largo: durada || ({ campana: .8, gira: .62, vuela: .6, late: .42, encuadra: .42, mece: .7, salta: .42, sube: .42, sale: .5, vuelta: .6, cierra: .4 })[gesto] || .42
    FrameAnimation { id: g; running: false; property real t: 0; property real p: 0
        onTriggered: { t += Math.max(1, Math.min(2, Math.round(frameTime * 60))) / 60 / Tema.lento; if (t >= v.largo) { p = 0; running = false } else p = t / v.largo } }
    Suave { id: ra; meta: v.tachado ? 1 : 0; dur: .3; durBaja: .24; vale: v.visible }
    // los arcos solo se mueven mientras busca de verdad; al encontrar red terminan la vuelta y se quedan llenos
    FrameAnimation { id: on; property real t: 0; running: false; onTriggered: { t += Math.min(2, Math.round(frameTime * 60) || 1) / 60 / Tema.lento; if (t >= 1.15) { t = 0; if (!v.busca) running = false } } }
    onBuscaChanged: if (busca && visible) { on.t = 0; on.running = true }
    onVisibleChanged: if (!visible) { on.running = false; g.running = false; g.p = 0 }
    // e: llega frenando; onda: va y vuelve apagandose, siempre empieza y acaba en cero
    readonly property real q: g.p; readonly property real e: 1 - Math.pow(1 - q, 3)
    readonly property real onda: Math.sin(q * 12.566) * Math.pow(1 - q, 1.6); readonly property real ida: Math.pow(Math.sin(Math.PI * Math.pow(q, .7)), 2)
    readonly property bool candado: gesto === "cierra" && g.running
    readonly property real arco: q < .22 ? 1 - Math.pow(1 - q / .22, 2) : q < .32 ? 1 : q < .55 ? 1 - Math.pow((q - .32) / .23, 2) : 0; readonly property real golpe: q > .55 ? Math.sin(Math.PI * (q - .55) / .45) * (1 - q) * 2.2 : 0
    Item {
        id: cu; anchors.fill: parent
        transform: [ Rotation { origin.x: v.width / 2; origin.y: v.gesto === "campana" ? v.height * .12 : v.height / 2
                angle: v.gesto === "campana" ? 17 * v.onda : v.gesto === "gira" ? 180 * v.e : v.gesto === "vuelta" ? 360 * v.e : v.gesto === "mece" ? -26 * v.ida : 0 },
            Scale { origin.x: v.width / 2; origin.y: v.height / 2; readonly property real k: v.gesto === "late" ? 1 - .16 * v.ida : v.gesto === "encuadra" ? 1 - .2 * v.ida : 1; xScale: k; yScale: k },
            Translate { x: v.gesto === "sale" ? 6 * v.ida : 0; y: v.gesto === "vuela" ? (v.q < .42 ? -v.tam * .95 * Math.pow(v.q / .42, 2) : v.q > 0 ? v.tam * .95 * Math.pow(1 - (v.q - .42) / .58, 3) : 0) : v.gesto === "salta" || v.gesto === "sube" ? -4 * v.ida : 0 } ]
        opacity: v.gesto === "vuela" && g.running ? (v.q < .42 ? 1 - Math.pow(v.q / .42, 2) : Math.min(1, (v.q - .42) / .3)) : 1
        layer { enabled: v.mueve && !v.candado; smooth: true }   // la imagen recorta lo que se sale, y el arco del candado se sale
        Simbolo { id: s; anchors.centerIn: parent; tam: v.tam; lleno: v.lleno; color: v.color; visible: !ra.running && !on.running && !v.candado; opacity: cf.running ? cf.val : 1; scale: cf.running ? .7 + .3 * cf.val : 1; text: v.otro !== "" && v.tachado ? v.otro : v.icono }
        Loader { anchors.fill: parent; active: cf.running; sourceComponent: Simbolo { anchors.centerIn: parent; tam: v.tam; lleno: v.lleno; color: v.color; text: v.previo; opacity: 1 - cf.val; scale: 1 - .3 * cf.val } }
        // el candado en dos piezas: arriba el arco, que se estira y cae; abajo el cuerpo, que acusa el golpe
        Loader { anchors.fill: parent; active: v.candado; sourceComponent: Item { readonly property real corte: Math.round(v.tam * .345); transform: Translate { y: v.tam * .07 * v.golpe }
            Item { y: -v.tam; width: v.tam; height: v.tam + corte; clip: true; transform: Scale { origin.y: v.tam + corte; yScale: 1 + .42 * v.arco } Simbolo { anchors.horizontalCenter: parent.horizontalCenter; y: v.tam + (v.tam - height) / 2; tam: v.tam; color: v.color; text: "lock"; layer.enabled: true } }
            Item { y: corte; width: v.tam; height: v.tam; clip: true; Simbolo { anchors.horizontalCenter: parent.horizontalCenter; y: -corte + (v.tam - height) / 2; tam: v.tam; color: v.color; text: "lock" } } } }
        Repeater { model: on.running && !ra.running ? ["wifi_1_bar", "wifi_2_bar", "wifi"] : []
            Simbolo { required property int index; required property string modelData; anchors.centerIn: parent; tam: v.tam; color: v.color; text: modelData; readonly property real u: Math.max(0, Math.min(1, (on.t - .2 * index) / .26)); readonly property real w: Math.max(0, Math.min(1, (on.t - .85) / .28)); opacity: index === 0 ? 1 : v.busca ? .12 + .88 * u * u * (3 - 2 * u) * (1 - w * w * (3 - 2 * w)) : .12 + .88 * u * u * (3 - 2 * u) } }
        ShaderEffect { visible: ra.running; anchors.fill: parent; property real lado: v.tam; property real raya: ra.val; property color tinta: v.color; property var src: ShaderEffectSource { sourceItem: ra.running ? molde : null; hideSource: true; smooth: true } fragmentShader: "tacha.frag.qsb" }
        Item { id: molde; anchors.fill: parent; visible: ra.running; Simbolo { anchors.centerIn: parent; tam: v.tam; color: "white"; text: v.icono } }
    }
}
