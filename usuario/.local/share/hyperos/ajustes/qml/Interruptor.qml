import QtQuick
import "."
Item { id: i
    property bool on: false; property bool activo: true; implicitWidth: 44; implicitHeight: 25; opacity: activo ? 1 : .4
    Resorte { id: r; meta: i.on ? 1 : 0; z: .95; resp: .346; vale: i.visible }
    Rectangle { anchors.fill: parent; radius: height / 2; color: Tema.sinAzul }
    Rectangle { anchors.fill: parent; radius: height / 2; color: Tema.azul; opacity: Math.max(0, Math.min(1, r.val)) }
    Rectangle { y: 3; readonly property real q: Math.max(0, Math.min(1, r.val)); readonly property real mas: 7 * Math.sin(Math.PI * q); x: 3 + (i.width - 25) * r.val - mas * q; width: 19 + mas; height: 19; radius: 9.5; color: "#f4f4f4" }
}
