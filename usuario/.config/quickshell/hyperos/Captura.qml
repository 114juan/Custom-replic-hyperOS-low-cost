// Captura de pantalla como en HyperOS: destello breve y la imagen (o la zona recortada) se encoge hasta la esquina
import QtQuick
import QtQuick.Effects
Item {
    id: c
    property bool activa: false; property var foto: null; property rect zo: Qt.rect(0, 0, width, height); signal lista()
    readonly property bool toda: zo.width >= width && zo.height >= height
    readonly property vector4d uv: Qt.vector4d(zo.x / width, zo.y / height, zo.width / width, zo.height / height)
    readonly property real esc: Math.min(1, 232 / zo.width, 190 / zo.height)
    readonly property int mw: Math.max(56, Math.round(zo.width * esc)); readonly property int mh: Math.max(40, Math.round(zo.height * esc)); readonly property int mx: width - mw - 20; readonly property int my: 44
    anchors.fill: parent; visible: activa
    function abre(q) { zo = q; enc.va(0, 1); destello.restart() }
    readonly property real k: enc.val; Resorte { id: enc; z: .95; entra: .46; retraso: 70; fin: .001; onLlego: if (c.activa) c.lista() }
    RectangularShadow { anchors.fill: marco; radius: marco.radius; blur: 26; color: "#000000"; opacity: .5 * Math.min(1, c.k * 3) }
    Rectangle { id: marco; x: c.zo.x + (c.mx - c.zo.x) * c.k; y: c.zo.y + (c.my - c.zo.y) * c.k; width: c.zo.width + (c.mw - c.zo.width) * c.k; height: c.zo.height + (c.mh - c.zo.height) * c.k; radius: 16 * Math.min(1, c.k * 2.5); color: "#ffffff"
        Foto { readonly property real b: 2 * Math.min(1, c.k * 2.5); x: b; y: b; width: parent.width - 2 * b; height: parent.height - 2 * b; src: c.foto; uv: c.uv; radio: Math.max(0, marco.radius - b) } }
    Rectangle { x: c.zo.x; y: c.zo.y; width: c.zo.width; height: c.zo.height; color: "#ffffff"; opacity: 0; NumberAnimation on opacity { id: destello; running: false; from: .55; to: 0; duration: 260 * Tema.lento; easing.type: Easing.OutQuad } }
}
