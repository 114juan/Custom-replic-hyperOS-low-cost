// Sol del brillo: gira y alarga los rayos con el nivel; su angulo es el propio nivel
import QtQuick
ShaderEffect {
    id: s
    property real lado: 26; property real nivel: 1; property real giro: 0; property color tinta: Tema.texto; readonly property real rayo: Math.max(0, Math.min(1, nivel * 1.05))
    width: lado; height: lado; fragmentShader: "sol.frag.qsb"
}
