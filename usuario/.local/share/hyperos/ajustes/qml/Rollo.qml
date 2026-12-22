// Zona que se desplaza: rueda con muelle (sin rebote), panel tactil directo e indicador fino
import QtQuick
import "."
Flickable {
    id: f
    property alias muelle: m; property int techo: 0   // lo que tapa por arriba una cabecera fija
    readonly property real tope: Math.max(0, contentHeight - height)
    boundsBehavior: Flickable.StopAtBounds; flickDeceleration: 2600; maximumFlickVelocity: 4200; clip: true; interactive: tope > 0
    function lleva(y, suave) { const d = Math.max(0, Math.min(tope, y)); if (suave === false) { m.salta(d); m.meta = d; contentY = d; return } if (!m.running) m.salta(contentY); m.meta = d }
    function muestra(item) { const p = item.mapToItem(contentItem, 0, 0).y, a = m.running ? m.meta : contentY; if (p < a + 10 + techo) lleva(p - 44 - techo); else if (p + item.height > a + height - 10) lleva(p + item.height - height + 24) }
    Resorte { id: m; z: 1; resp: .34; fin: .3; onValChanged: if (running) f.contentY = val }
    onMovementStarted: m.running = false; onTopeChanged: if (contentY > tope) { m.running = false; contentY = tope }
    MouseArea { parent: f; anchors.fill: parent; acceptedButtons: Qt.NoButton; z: 10
        onWheel: w => { if (f.tope <= 0) { w.accepted = false; return } if (w.pixelDelta.y) { m.running = false; f.contentY = Math.max(0, Math.min(f.tope, f.contentY - w.pixelDelta.y)) } else f.lleva((m.running ? m.meta : f.contentY) - w.angleDelta.y * .95) } }
    Rectangle { parent: f; z: 11; x: f.width - 5; width: 3; radius: 1.5; color: "#4a4a4c"; height: Math.max(36, f.height * f.height / Math.max(1, f.contentHeight)); y: f.tope > 0 ? f.contentY / f.tope * (f.height - height - 8) + 4 : 0; opacity: f.tope > 0 && (f.moving || m.running || quieto.running) ? 1 : 0; Behavior on opacity { Curva { dura: 260 } } }
    Timer { id: quieto; interval: 700 }
    onContentYChanged: quieto.restart()
}
