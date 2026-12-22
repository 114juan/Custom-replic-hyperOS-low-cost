// Bateria como la de la tablet: pastilla que se llena segun la carga, con el numero dentro; enchufada, en verde
import QtQuick
Item {
    id: p
    property real nivel: 1; readonly property bool poca: nivel <= .2 && !enchufada; property bool enchufada: false
    property real ancho: 28; property real alto: 15; property color llena_: Tema.claro; property color resto: "#7e7e83"; property color numero: "#111112"
    width: ancho + 3; height: alto
    Rectangle { width: p.ancho; height: p.alto; radius: p.alto * .32; antialiasing: true; color: p.resto }
    Rectangle { x: p.ancho + 1; y: (p.alto - height) / 2; width: 2; height: 5; radius: 1; antialiasing: true; color: p.nivel > .97 ? lle.color : p.resto }
    Item { width: Math.max(3, Math.round(p.ancho * nv.val)); height: p.alto; clip: true; Rectangle { id: lle; width: p.ancho; height: p.alto; radius: p.alto * .32; antialiasing: true; color: p.poca ? Tema.rojo : p.enchufada ? "#34c759" : p.llena_; Behavior on color { ColorAnimation { duration: 260 } } } }
    Suave { id: nv; meta: Math.max(0, Math.min(1, p.nivel)); dur: .5; vale: p.visible }
    Text { width: p.ancho; height: p.alto; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: Math.round(p.nivel * 100); color: p.poca ? "#ffffff" : p.enchufada ? "#0b2412" : p.numero; font { family: Tema.letra; pixelSize: p.nivel >= .995 ? 10 : 11; weight: Font.DemiBold } }
}
