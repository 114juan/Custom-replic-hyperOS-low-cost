// Bateria como la de la tablet: pastilla que se llena segun la carga, con el numero dentro
import QtQuick
Item {
    id: p
    property real nivel: 1; readonly property bool poca: nivel <= .2
    width: 31; height: 15
    Rectangle { width: 28; height: 15; radius: 4.5; color: "#7e7e83" }
    Rectangle { x: 29; y: 5; width: 2; height: 5; radius: 1; color: p.nivel > .97 ? Tema.claro : "#7e7e83" }
    Item { width: Math.max(3, Math.round(28 * nv.val)); height: 15; clip: true; Rectangle { width: 28; height: 15; radius: 4.5; color: p.poca ? Tema.rojo : Tema.claro } }
    Suave { id: nv; meta: Math.max(0, Math.min(1, p.nivel)); dur: .5; vale: p.visible }
    Text { width: 28; height: 15; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: Math.round(p.nivel * 100); color: p.poca ? "#ffffff" : "#111112"; font { family: Tema.letra; pixelSize: 11; weight: Font.DemiBold } }
}
