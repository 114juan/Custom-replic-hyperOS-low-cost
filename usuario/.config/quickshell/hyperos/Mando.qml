// Boton de reproduccion. Con «otro», cambia de un dibujo al otro fundiendolos en su sitio (reproducir <-> pausa).
// Con «hacia», el dibujo se adelanta un poco hacia donde va la cancion y vuelve
import QtQuick
Item {
    id: b
    property string icono; property string otro: ""; property bool cambia: false; property int hacia: 0; property real tam: 34; property bool puede: true; signal toca()
    width: tam; height: tam; opacity: puede ? 1 : .35; Behavior on opacity { Curva { duration: 200 } } Hunde { id: h; zona: z; a: .84 } scale: h.val; layer { enabled: h.val !== 1; smooth: true }
    Suave { id: c; meta: b.cambia ? 1 : 0; dur: .26; vale: b.visible }
    Suave { id: av; dur: .36; readonly property real x: running ? Math.sin(Math.PI * val) : 0 }
    transform: Translate { x: b.hacia * 5 * av.x }
    Simbolo { anchors.centerIn: parent; text: b.icono; tam: b.tam; visible: c.val < 1; opacity: 1 - c.val; scale: 1 - .35 * c.val; rotation: 45 * c.val; layer { enabled: c.running && b.otro !== ""; smooth: true } }
    Simbolo { anchors.centerIn: parent; visible: b.otro !== "" && c.val > 0; text: b.otro; tam: b.tam; opacity: c.val; scale: .65 + .35 * c.val; rotation: -45 * (1 - c.val); layer { enabled: c.running; smooth: true } }
    MouseArea { id: z; anchors { fill: parent; margins: -8 } enabled: b.puede; onClicked: { if (b.hacia) av.va(0, 1); b.toca() } }
}
