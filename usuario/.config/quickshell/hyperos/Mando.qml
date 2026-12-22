// Boton de reproduccion. Con «otro», cambia de un dibujo al otro fundiendolos en su sitio (reproducir <-> pausa)
import QtQuick
Item {
    id: b
    property string icono; property string otro: ""; property bool cambia: false; property real tam: 34; property bool puede: true; signal toca()
    width: tam; height: tam; opacity: puede ? 1 : .35; Hunde { id: h; zona: z; a: .84 } scale: h.val; layer { enabled: h.val !== 1; smooth: true }
    Resorte { id: c; meta: b.cambia ? 1 : 0; z: 1; entra: .22; sale: .22 }
    Simbolo { anchors.centerIn: parent; text: b.icono; tam: b.tam; opacity: 1 - c.val; scale: 1 - .3 * c.val }
    Simbolo { anchors.centerIn: parent; visible: b.otro !== ""; text: b.otro; tam: b.tam; opacity: c.val; scale: .7 + .3 * c.val }
    MouseArea { id: z; anchors { fill: parent; margins: -8 } enabled: b.puede; onClicked: b.toca() }
}
