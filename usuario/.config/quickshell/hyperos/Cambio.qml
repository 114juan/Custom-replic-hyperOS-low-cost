// Interruptor de dos posiciones entre emojis (0) y portapapeles (1)
import QtQuick
Rectangle {
    id: c; property int cual: 0; signal otro()
    width: 96; height: 44; radius: 22; color: "#1a1a1b"
    Rectangle { x: 4 + 44 * c.cual; y: 4; width: 44; height: 36; radius: 18; color: "#3a3a3d" }
    Repeater { model: ["mood", "content_paste"]
        Item { id: i; required property var modelData; required property int index; x: 4 + 44 * index; y: 0; width: 44; height: 44
            Simbolo { anchors.centerIn: parent; text: i.modelData; tam: 21; lleno: c.cual === i.index; color: c.cual === i.index ? Tema.azul : m.containsMouse ? Tema.texto : "#8f8f94"; Hunde { id: h; zona: m; a: .84 } scale: h.val; layer { enabled: h.val !== 1; smooth: true } }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: if (c.cual !== i.index) c.otro() } } }
}
