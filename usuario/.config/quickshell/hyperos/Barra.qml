// Deslizador vertical grueso (brillo y volumen). El nivel va pegado al puntero; si se pulsa lejos, se desliza hasta alli.
// Al tirar mas alla del tope cede unos pixeles y vuelve. El icono cuenta lo que pasa: el sol gira, el altavoz abre sus ondas
import QtQuick
Item {
    id: b
    property real valor: 0; property string tipo: "vol"; property bool mudo: false; property color tinte: Tema.azul; property color color: Tema.boton; property real radius: 24
    property real previo: 0; property bool lista: false; readonly property real nivel: Math.max(0, Math.min(1, valor + resto.val))
    signal mueve(real v)
    Component.onCompleted: { previo = valor; vuelta.salta(giroDe(valor)); lista = true }
    // el angulo del sol ES el nivel (media vuelta de punta a punta), como en la tablet: medido en sus capturas, 8 grados con el brillo al 55 %
    property real paso45: 0; function giroDe(v) { return v * 180 + paso45 }
    onVisibleChanged: if (visible && tipo === "bri" && lista) { paso45 = 0; vuelta.salta(giroDe(valor)) }
    // lo que falta por recorrer se va gastando aparte: asi ni salta al pulsar ni se queda atras al arrastrar
    Suave { id: resto; dur: .3 }
    Suave { id: vuelta; dur: .42 }
    onValorChanged: {
        const d = valor - previo; previo = valor; if (!lista || Math.abs(d) < .0001) return
        if (visible && !(zona.arrastra && Math.abs(d) < .12)) { const v = resto.vel, x = resto.val - d; resto.salta(x); resto.vel = v; resto.meta = 0; resto.arranca() }
        if (tipo !== "bri" || !visible) return
        if (!zona.pressed) paso45 += d > 0 ? 45 : -45   // con teclas o rueda da ademas un octavo de vuelta: es igual que no darlo, pero se ve
        vuelta.meta = giroDe(valor)
    }
    Suave { id: cede; meta: zona.pasa; dur: .16; durBaja: .4 }
    transform: Scale { origin.x: b.width / 2; origin.y: zona.arriba ? b.height : 0; yScale: 1 + cede.val * .045; xScale: 1 - cede.val * .03 }
    ShaderEffect { anchors.fill: parent; property vector2d tam: Qt.vector2d(width, height); property real radio: b.radius; property real nivel: b.height * b.nivel; property color vacio: b.color; property color lleno: Tema.claro; fragmentShader: "nivel.frag.qsb" }
    Item { id: s; readonly property bool cubre: b.height * b.nivel > 35; property color tinta: cubre ? b.tinte : Tema.texto; Behavior on tinta { ColorAnimation { duration: 140 } }
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 22 } width: 27; height: 27
        Sol { visible: b.tipo === "bri"; lado: 27; nivel: b.nivel; giro: vuelta.val; tinta: s.tinta }
        Altavoz { visible: b.tipo !== "bri"; lado: 27; nivel: b.valor; mudo: b.mudo; tinta: s.tinta } }
    MouseArea { id: zona; anchors.fill: parent; preventStealing: true
        property bool arrastra: false; property bool arriba: true; property real pasa: 0
        function pon(y) { const f = 1 - y / height, m = Math.max(0, f - 1, -f); if (m > 0) arriba = f > 1; pasa = m > 0 ? m / (m + .6) : 0; b.mueve(Math.max(0, Math.min(1, f))) }
        function suelta() { arrastra = false; pasa = 0 }
        onPressed: e => pon(e.y); onPositionChanged: e => { arrastra = true; pon(e.y) } onReleased: suelta(); onCanceled: suelta()
        onWheel: w => b.mueve(Math.max(0, Math.min(1, b.valor + (w.angleDelta.y > 0 ? .05 : -.05)))) }
}
