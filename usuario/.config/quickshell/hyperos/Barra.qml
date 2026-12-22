// Deslizador vertical grueso (brillo y volumen): relleno de borde recto e icono fijo que cambia de color al cubrirlo
import QtQuick
Item {
    id: b
    property real valor: 0; property string icono: ""; property color tinte: Tema.azul; property color color: Tema.boton; property real radius: 24
    property real nivel: valor; Behavior on nivel { enabled: !zona.pressed; Curva { duration: 400 } }
    signal mueve(real v)
    ShaderEffect { anchors.fill: parent; property vector2d tam: Qt.vector2d(width, height); property real radio: b.radius; property real nivel: b.height * b.nivel; property color vacio: b.color; property color lleno: Tema.claro; fragmentShader: "nivel.frag.qsb" }
    Simbolo { id: s; readonly property bool cubre: b.height * b.nivel > 35; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 22 } text: b.icono; color: cubre ? b.tinte : Tema.texto; Behavior on color { ColorAnimation { duration: 140 } } tam: 26 }
    MouseArea { id: zona; anchors.fill: parent; preventStealing: true
        function pon(y) { b.mueve(Math.max(0, Math.min(1, 1 - y / height))) }
        onPressed: e => pon(e.y); onPositionChanged: e => pon(e.y); onWheel: w => b.mueve(Math.max(0, Math.min(1, b.valor + (w.angleDelta.y > 0 ? .05 : -.05)))) }
}
