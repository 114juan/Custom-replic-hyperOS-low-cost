// Globo rojo con los avisos sin leer, como en los iconos de la tablet
import QtQuick
Rectangle {
    id: g; property int n: 0; property int tam: 18; property int ultimo: 1; onNChanged: { if (n > ultimo && ve.val > .9 && visible) pum.restart(); if (n > 0) ultimo = n }
    property real late: 1; SequentialAnimation { id: pum; NumberAnimation { target: g; property: "late"; to: 1.22; duration: 130 * Tema.lento; easing.type: Easing.OutQuad } NumberAnimation { target: g; property: "late"; to: 1; duration: 300 * Tema.lento; easing.type: Easing.InOutQuad } }
    Resorte { id: ve; meta: g.n > 0 ? 1 : 0; z: 1; entra: .36; sale: .2 } visible: ve.val > .02; scale: ve.val * late; layer { enabled: g.scale !== 1; smooth: true } opacity: Math.min(1, ve.val * 2)
    height: tam; width: Math.max(tam, t.implicitWidth + tam * .55); radius: height / 2; color: "#fa382e"
    Text { id: t; anchors.centerIn: parent; text: g.ultimo > 99 ? "99+" : g.ultimo; color: "white"; font { family: Tema.letra; pixelSize: g.tam * .64; weight: Font.Medium } }
}
