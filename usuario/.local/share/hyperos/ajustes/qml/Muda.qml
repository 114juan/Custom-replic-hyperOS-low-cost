// Simbolo que, al cambiar de dibujo, funde el viejo con el nuevo en su sitio. Quieto es una sola letra, nitida y sin gasto
import QtQuick
import "."
Item { id: m
    property string text; property int tam: 22; property bool lleno: false; property color color: Tema.texto; property real crece: 0   // crece: cuanto mas pequeño entra el nuevo
    property string ahora; property string antes; property real k: 1
    implicitWidth: tam; implicitHeight: tam
    Component.onCompleted: ahora = text
    onTextChanged: { if (ahora === "" || !visible || Tema.quieto) { ahora = text; return } if (text === ahora) return; antes = ahora; ahora = text; k = 0; pasa.restart() }
    Curva { id: pasa; target: m; property: "k"; to: 1; dura: 260 * Tema.lento }
    Simbolo { visible: m.k < 1; anchors.centerIn: parent; text: m.antes; tam: m.tam; lleno: m.lleno; color: m.color; opacity: 1 - m.k; scale: 1 - m.crece * m.k }
    Simbolo { anchors.centerIn: parent; text: m.ahora; tam: m.tam; lleno: m.lleno; color: m.color; opacity: m.k; scale: 1 - m.crece * (1 - m.k) }
}
