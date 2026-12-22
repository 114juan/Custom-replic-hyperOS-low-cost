// Texto que se releva: el nuevo sube a su sitio mientras el anterior se funde. Solo si se esta viendo; si no, cambia sin mas.
// Con «pasea», si no cabe, no se corta con puntos: los bordes se difuminan y pasa de largo una vez cuando se abre la capa
import QtQuick
Item {
    id: r
    property string text: ""; property color color: Tema.texto; property int tam: 14; property int peso: Font.Normal; property real sube: 7
    property string viejo: ""; property string nuevo: ""; property bool lista: false; property bool quieto: false   // quieto: cambia sin animar
    property bool pasea: false; readonly property bool largo: pasea && !k.running && b.implicitWidth > width + 1 && width > 0
    implicitHeight: b.implicitHeight; implicitWidth: b.implicitWidth; height: implicitHeight
    Component.onCompleted: { nuevo = text; lista = true }
    onTextChanged: { if (!lista) return; if (visible && !quieto && nuevo !== "") { viejo = nuevo; nuevo = text; k.va(0, 1) } else { k.salta(1); nuevo = text } }
    Suave { id: k; val: 1; meta: 1; dur: .32 }
    Text { visible: k.running; width: r.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: r.viejo; color: r.color; opacity: Math.max(0, 1 - k.val * 1.7); y: -r.sube * k.val; font { family: Tema.letra; pixelSize: r.tam; weight: r.peso } }
    Text { id: b; visible: !r.largo; width: r.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: r.nuevo; color: r.color; opacity: Math.max(0, Math.min(1, k.val * 1.5 - .5)); y: r.sube * (1 - k.val); font { family: Tema.letra; pixelSize: r.tam; weight: r.peso } }
    // la letra se dibuja una sola vez en su textura; lo que se mueve es la ventana por la que se mira
    readonly property bool anda: largo && !quieto && visible
    onAndaChanged: { paso.stop(); paso.va = 0; if (anda) espera.restart(); else espera.stop() }
    Timer { id: espera; interval: 1400 * Tema.lento; onTriggered: paso.start() }
    FrameAnimation { id: paso; property real va: 0; readonly property real fin: cinta.item ? cinta.item.largo + cinta.item.hueco : 0
        onTriggered: { const s = Math.min(1, va / 24 + .12, (fin - va) / 24 + .05); va += 34 * s * Math.min(.034, frameTime) / Tema.lento; if (va >= fin - .3) { va = 0; stop() } } }
    Loader { id: cinta; active: r.largo; sourceComponent: ShaderEffect {
        width: r.width; height: r.height; property real ancho: width; property real largo: t.width; property real hueco: 34; property real va: paso.va; property var src: ShaderEffectSource { sourceItem: t; hideSource: true; smooth: true } fragmentShader: "marcha.frag.qsb"
        Text { id: t; width: Math.ceil(implicitWidth); height: r.height; textFormat: Text.PlainText; text: r.nuevo; color: r.color; font { family: Tema.letra; pixelSize: r.tam; weight: r.peso } } } }
}
