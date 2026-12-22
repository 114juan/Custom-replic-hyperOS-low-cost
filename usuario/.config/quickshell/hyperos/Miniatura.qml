// Miniatura de la ultima captura: se queda unos segundos; clic = abrir, papelera = descartar
import Quickshell
import QtQuick
import QtQuick.Effects
PanelWindow {
    id: m
    property string archivo: ""; property string src: ""; property bool activa: false; property int mw: 232; property int mh: 130; property vector4d uv: Qt.vector4d(0, 0, 1, 1)
    function muestra(foto, f, w, h, z) { mw = w; mh = h; uv = z; src = foto; archivo = f; activa = true; tirada = false; sal.salta(0); fin.restart() }
    // descartar no es lo mismo que dejarla ir: se encoge hacia la papelera y desaparece ahi
    property bool tirada: false; Suave { id: va; meta: m.tirada ? 1 : 0; dur: .36; durBaja: .001; onLlego: if (m.tirada) { m.quita(); m.tirada = false } }
    function quita() { activa = false; sal.salta(1) }
    Timer { id: fin; interval: 4200; running: false; onTriggered: if (zona.containsMouse || tira.containsMouse) restart(); else m.activa = false }
    anchors { top: true; right: true } margins.right: viva ? 0 : -400; exclusionMode: ExclusionMode.Ignore; aboveWindows: true; focusable: false; color: "transparent"
    // tampoco se oculta (ver Osd.qml): sin captura queda vacia y deja pasar los clics
    readonly property bool viva: activa || sal.val < .99 && src !== ""; implicitWidth: mw + 40; implicitHeight: mh + 80
    mask: Region { x: m.viva ? 0 : m.mw + 39; width: m.viva ? m.mw + 40 : 1; height: m.viva ? m.mh + 80 : 1 }
    Resorte { id: sal; meta: m.activa ? 0 : 1; z: 1; entra: .34; sale: .3; val: 1 }
    Image { id: im; visible: false; cache: false; source: m.viva ? m.src : "" }
    Item { visible: m.viva; x: 20 + (m.mw + 30) * sal.val; y: 44; width: m.mw; height: m.mh; Hunde { id: h; zona: zona; a: .96 } scale: h.val; transform: Scale { origin.x: m.mw - 27; origin.y: m.mh - 27; xScale: 1 - .72 * va.val; yScale: xScale }
        RectangularShadow { anchors.fill: parent; radius: 16; blur: 26; color: "#000000"; opacity: .5 * (1 - va.val) }
        Rectangle { anchors.fill: parent; radius: 16; color: "#ffffff"; opacity: Math.max(0, 1 - 2.2 * va.val) }
        Foto { x: 2; y: 2; width: parent.width - 4; height: parent.height - 4; src: im; uv: m.uv; radio: 14; opacity: 1 - va.val * va.val * va.val }
        // arrastrar a la derecha la aparta (basta un tiron corto); hacia la izquierda cede un poco y vuelve
        DragHandler { id: dr; target: null; yAxis.enabled: false; dragThreshold: 8; grabPermissions: PointerHandler.CanTakeOverFromAnything; readonly property real largo: m.mw + 30
            onActiveTranslationChanged: if (active) { const x = activeTranslation.x; sal.salta((x > 0 ? x : x / (1 - x / 60)) / largo); sal.vel = centroid.velocity.x / largo }
            onActiveChanged: { if (active) { fin.stop(); return } const v = sal.vel, x = sal.val; if ((x + v * .16) * largo > 70) m.activa = false; else { sal.vel = v * .4; fin.restart() } sal.arranca() } }
        MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; onClicked: { m.activa = false; Quickshell.execDetached(["xdg-open", m.archivo]) } }
        Rectangle { anchors { right: parent.right; bottom: parent.bottom; margins: 10 } width: 34; height: 34; radius: 17; color: tira.containsMouse ? Tema.rojo : "#d01c1c1e"; opacity: m.tirada ? 1 - va.val : zona.containsMouse || tira.containsMouse ? 1 : 0; Behavior on opacity { enabled: !m.tirada; NumberAnimation { duration: 140 } } Behavior on color { ColorAnimation { duration: 160 } }
            Hunde { id: ht; zona: tira; a: .86 } scale: ht.val; layer { enabled: ht.val !== 1; smooth: true }
            Vivo { id: cubo; anchors.centerIn: parent; icono: "delete"; gesto: "mece"; durada: .36; tam: 19 }
            MouseArea { id: tira; anchors.fill: parent; hoverEnabled: true; onClicked: { if (m.tirada) return; fin.stop(); cubo.haz(); m.tirada = true; Quickshell.execDetached(["gio", "trash", m.archivo]) } } }
    }
}
