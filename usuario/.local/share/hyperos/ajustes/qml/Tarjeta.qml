// Grupo de filas con su subtitulo encima. Entra en cascada segun su orden en la pagina
import QtQuick
import "."
Item { id: t
    property string grupo; property int orden: -1; property var pagina: null; default property alias filas: col.data; property alias color: caja.color; property bool suelta: false; property alias extra: cab.data; property alias cuerpo: col; property alias pie: nota.text; property bool pegada: false
    readonly property real k: pagina && orden >= 0 ? pagina.fase(orden) : 1
    width: parent ? parent.width : 0; implicitHeight: cab.height + col.height + (nota.visible ? nota.height + 8 : 0); height: visible ? implicitHeight : 0; opacity: k; visible: col.height > 0 || suelta; transform: Translate { y: 16 * (1 - t.k) }
    Item { id: cab; width: parent.width; height: t.grupo ? (t.orden === 0 ? 34 : 37) - (t.pegada ? 0 : 4) : 0; Text { visible: t.grupo !== ""; x: 14; anchors { bottom: parent.bottom; bottomMargin: 9 } text: t.grupo; color: Tema.grupo; font { family: Tema.letra; pixelSize: 13 } } }
    Rectangle { id: caja; anchors { top: cab.bottom; left: parent.left; right: parent.right } height: col.height; radius: Tema.radio; color: Tema.tarjeta; Column { id: col; width: parent.width } }
    Text { id: nota; visible: text !== ""; anchors { top: caja.bottom; topMargin: 8; left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14 } color: Tema.tenue; wrapMode: Text.WordWrap; font { family: Tema.letra; pixelSize: 12 } }
}
