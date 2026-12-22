// Sol del brillo, igual que en el centro de control: gira y alarga los rayos con el nivel
import QtQuick
import "."
ShaderEffect {
    id: s
    property real lado: 22; property real nivel: 1; property bool agarrado: false; property color tinta: Tema.texto; property real giro: g.val; readonly property real rayo: Math.max(0, Math.min(1, nivel * 1.05)); property real previo: -1
    Resorte { id: g; z: .99; resp: .5; fin: .02 }
    // el angulo es el nivel (media vuelta de punta a punta), como en la tablet; con teclas o rueda da ademas un octavo de vuelta
    property real paso45: 0
    onNivelChanged: { if (previo < 0) { previo = nivel; return } const d = nivel - previo; previo = nivel; if (!agarrado && Math.abs(d) > .0001) paso45 += d > 0 ? 45 : -45; g.meta = nivel * 180 + paso45 }
    Component.onCompleted: { previo = nivel; g.salta(nivel * 180) }
    width: lado; height: lado; fragmentShader: "sol.frag.qsb"
}
