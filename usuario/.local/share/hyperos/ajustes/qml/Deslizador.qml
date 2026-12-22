// Deslizador grueso: se agarra en cualquier punto. «mueve» llega mientras se arrastra, «suelta» al terminar
import QtQuick
import "."
Item { id: d
    property real valor: 0; property real paso: .05; property bool gris: false; property bool activo: true; readonly property alias agarrado: m.pressed; signal mueve(real v); signal suelta(real v)
    property real vivo: valor; onValorChanged: if (!m.pressed && !espera.running) vivo = valor
    height: 25; opacity: activo ? 1 : .4
    function pon(v) { v = Math.max(0, Math.min(1, v)); if (Math.abs(v - vivo) < .0005) return; vivo = v; d.mueve(v) }
    function teclaPaso(n) { pon(Math.round((vivo + n * paso) * 1000) / 1000); espera.restart(); d.suelta(vivo) }
    Timer { id: espera; interval: 350; onTriggered: if (!m.pressed) d.vivo = Qt.binding(() => d.valor) }   // el sistema tarda un poco en contar el cambio
    Resorte { id: r; meta: d.vivo; z: .9; resp: m.pressed ? .15 : .35; vale: d.visible }
    readonly property real x_: height + (width - height) * Math.max(0, Math.min(1, r.val))
    Rectangle { anchors.fill: parent; radius: height / 2; color: Tema.carril }
    Rectangle { width: d.x_; height: parent.height; radius: height / 2; color: d.gris ? "#44587b" : Tema.desliza; Behavior on color { ColorAnimation { duration: 220 * Tema.lento } } }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; x: d.x_ - d.height + 3.5; width: 18; height: 18; radius: 9; color: "#f6f7fb"; scale: m.pressed ? 1.1 : 1; Behavior on scale { Curva { dura: 180 } } }
    MouseArea { id: m; anchors.fill: parent; anchors.margins: -5; enabled: d.activo; preventStealing: true; function p(x) { d.pon((x - 5 - d.height / 2) / (d.width - d.height)) }
        onPressed: e => p(e.x); onPositionChanged: e => { if (pressed) p(e.x) } onReleased: { espera.restart(); d.suelta(d.vivo) } onCanceled: espera.restart() }
}
