// Luz fluida de HyperOS 4 al cambiar un interruptor: solo existe mientras se mueve, en reposo no cuesta nada
// Uso: Luz { id: l; on: f.on; raton: fm; radio: f.radius }   y en el color del fondo: Behavior on color { enabled: !l.visible ... }
import QtQuick
ShaderEffect {
    id: l
    property bool on; property MouseArea raton; property real radio: 20; property real radio_: radio + .6
    property vector2d tam: Qt.vector2d(width, height); property vector2d punto: Qt.vector2d(width / 2, height / 2); property color vieja: Tema.boton; property real p: av.val
    property real toque: 0
    Connections { target: l.raton; function onPressed(e) { l.toque = Date.now(); l.punto = Qt.vector2d(e.x + 1, e.y + 1) } }
    readonly property bool claro: visible && p < .42 ? !on : on   // de que color es ya el fondo bajo el contenido
    // lo mismo para un punto concreto: cambia justo cuando el borde de la luz pasa por encima (las cuentas son las de luz.frag)
    function claroEn(x, y) { if (!visible) return on; const a = Math.max(punto.x, tam.x - punto.x), b = Math.max(punto.y, tam.y - punto.y); return p * (Math.sqrt(a * a + b * b) + 26) - 13 < Math.hypot(x + 1 - punto.x, y + 1 - punto.y) - 4 ? !on : on }
    // solo si acaba de tocarlo la persona; si cambia por su cuenta (al leer el estado) basta el fundido normal
    onOnChanged: if (Date.now() - toque < 2500) { vieja = on ? Tema.boton : Tema.claro; av.va(0, 1); toque = 0 }
    Resorte { id: av; val: 1; meta: 1; z: 1; entra: .5; fin: .004 }
    anchors { fill: parent; margins: -1 } visible: av.running; fragmentShader: "luz.frag.qsb"
}
