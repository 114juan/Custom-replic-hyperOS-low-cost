// Las barritas de lo que suena: 5 trazos que suben y bajan cada uno a su aire; en pausa se quedan en puntos
import QtQuick
Item {
    id: o; property real fase: 0; property bool viva: true; property color color; width: 15; height: 13
    Suave { id: v; meta: o.viva ? 1 : 0; dur: .4 }
    Repeater { model: 5; Rectangle { required property int index; readonly property real f: o.fase * [5.1, 7.3, 6.1, 8.2, 5.7][index] + index * 1.9
        x: index * 3.25; width: 1.75; radius: .875; antialiasing: true; color: o.color; height: 2.5 + [8, 5, 10, 7, 9][index] * v.val * (.5 + .5 * Math.sin(f) * Math.cos(f * .43 + index)); y: (o.height - height) / 2 } }
}
