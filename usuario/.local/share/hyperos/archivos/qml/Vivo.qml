// Simbolo que cuenta con un gesto corto lo que acaba de pasar. Quieto es letra normal, nitida y sin gasto.
// Gestos: izq, der (se asoma hacia donde va), late, mece, salta, sube, vuelta, media, atras (gira al reves), niega, corta
import QtQuick
import "."
Item { id: v
    property string icono; property string gesto: ""; property int tam: 22; property bool lleno: false; property color color: Tema.texto; property real aprieta: 1
    implicitWidth: tam; implicitHeight: tam
    function haz(g) { if (g) gesto = g; if (!visible || gesto === "") return; r.t = 0; r.p = 0; r.running = true }
    readonly property real largo: ({ mece: .6, vuelta: .6, atras: .6, media: .46, niega: .46, salta: .4 })[gesto] || .36
    FrameAnimation { id: r; running: false; property real t: 0; property real p: 0; onTriggered: { t += Math.max(1, Math.min(2, Math.round(frameTime * 60))) / 60 / Tema.lento; if (t >= v.largo) { p = 0; running = false } else p = t / v.largo } }
    onVisibleChanged: if (!visible) { r.running = false; r.p = 0 }
    // todo empieza y acaba en su sitio: ida va y vuelve, e llega frenando, onda se apaga sola
    readonly property real ida: Math.pow(Math.sin(Math.PI * Math.pow(r.p, .7)), 2); readonly property real e: 1 - Math.pow(1 - r.p, 3); readonly property real onda: Math.sin(r.p * 12.566) * Math.pow(1 - r.p, 1.6)
    Item { anchors.fill: parent; layer { enabled: r.running || esc.xScale !== 1; smooth: true }
        transform: [ Rotation { origin.x: v.width / 2; origin.y: v.height / 2; angle: v.gesto === "mece" ? 15 * v.onda : v.gesto === "vuelta" ? 360 * v.e : v.gesto === "atras" ? -360 * v.e : v.gesto === "media" ? 90 * v.e * (r.running ? 1 : 0) : v.gesto === "corta" ? -14 * v.ida : 0 },
            Scale { id: esc; origin.x: v.width / 2; origin.y: v.height / 2; xScale: v.aprieta * (v.gesto === "late" ? 1 - .17 * v.ida : 1); yScale: xScale },
            Translate { x: v.gesto === "izq" ? -4 * v.ida : v.gesto === "der" ? 4 * v.ida : v.gesto === "niega" ? 4 * v.onda : 0; y: v.gesto === "salta" || v.gesto === "sube" ? -4 * v.ida : 0 } ]
        Simbolo { anchors.centerIn: parent; text: v.icono; tam: v.tam; lleno: v.lleno; color: v.color } }
}
