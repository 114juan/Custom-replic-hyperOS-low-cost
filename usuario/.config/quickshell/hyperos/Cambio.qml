// Interruptor de dos posiciones entre emojis (0) y portapapeles (1)
import QtQuick
Rectangle {
    id: c; property int cual: 0; signal otro(); function viaja() { p.va(1 - cual, cual) }   // viaja: se viene del otro lado
    Suave { id: p; dur: .32; meta: c.cual }
    width: 96; height: 44; radius: 22; color: "#1a1a1b"
    Rectangle { x: 4 + 44 * p.val - 5 * Math.sin(Math.PI * p.val); y: 4; width: 44 + 10 * Math.sin(Math.PI * p.val); height: 36; radius: 18; color: "#3a3a3d" }
    Repeater { model: ["mood", "content_paste"]
        Item { id: i; required property var modelData; required property int index; x: 4 + 44 * index; y: 0; width: 44; height: 44
            Simbolo { anchors.centerIn: parent; text: i.modelData; tam: 21; lleno: c.cual === i.index; color: Math.abs(p.val - i.index) < .5 ? Tema.azul : m.containsMouse ? Tema.texto : "#8f8f94"; Behavior on color { ColorAnimation { duration: 140 } } Hunde { id: h; zona: m; a: .84 } scale: h.val; layer { enabled: h.val !== 1; smooth: true } }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: if (c.cual !== i.index) c.otro() } } }
}
