// La pila de la barra de estado de la tablet: el numero dentro y el relleno segun la carga
import QtQuick
import "."
Item {
    id: b; property int nivel: 0; property bool carga: false; width: 30; height: 15
    Rectangle { id: cu; width: 27; height: 15; radius: 5; color: "#6a6a6c"
        Item { clip: true; height: parent.height; width: Math.round(27 * Math.max(.08, b.nivel / 100)); Rectangle { width: 27; height: 15; radius: 5; color: b.carga ? "#34c759" : b.nivel <= 20 ? "#fa382e" : "#ececee" } } 
        Text { anchors.centerIn: parent; text: b.nivel; color: "#0a0a0b"; font { family: Tema.letra; pixelSize: 11; weight: Font.Bold } } }
    Rectangle { x: 28; y: 5; width: 2; height: 5; radius: 1; color: b.nivel > 97 ? "#ececee" : "#6a6a6c" }
}
