// Un archivo o carpeta, en lista, cuadricula o mosaico. Se reutiliza al desplazarse.
import QtQuick
import "."
Item { id: e
    required property int idx; required property string nombre; required property string corto; required property string sub; required property string sub2; required property string icono; required property string mini
    required property bool sel; required property bool cortado; required property bool oculto; required property bool dir; required property bool sale; required property real ix; required property real iy; required property real dx; required property real dy; required property bool nuevo; required property int vez
    property var v; property real t: 1e6; property int apretado: -1; property int encima: -1; property int editando: -1; property bool quieta: true; property int recibe: -1; property real golpe: 0; property bool cambia: false
    readonly property int es: v.estilo; readonly property int ic: v.icono
    // aparicion: fundido corto de arriba hacia abajo
    readonly property real k: t > 1200 ? 1 : 1 - Math.pow(1 - Math.max(0, Math.min(1, (t - vez * 24) / 300)), 3)
    readonly property real f: v.f
    x: ix + dx * f; y: iy + dy * f + (1 - k) * 14; width: v.celdaW; height: v.celdaH; visible: idx >= 0
    property real ido: sale ? 1 : 0; Behavior on ido { enabled: e.sale; Curva { dura: 260 } }
    opacity: k * (nuevo ? 1 - f : 1) * (1 - ido) * apaga; property real apaga: cortado ? .42 : oculto ? .6 : 1; Behavior on apaga { enabled: e.cambia; Curva { dura: 260 } } readonly property real crece: (1 - .08 * ido) * (nuevo ? 1 - .06 * f : 1) * (sel && golpe > 0 ? 1 - .1 * golpe : 1)   // solo el icono: la letra escalada se ve rota
    Rectangle { visible: e.es < 2; x: e.es ? 4 : 0; y: e.es ? 2 : 1; width: parent.width - 2 * x; height: parent.height - 2 * y; radius: 14; color: "white"; opacity: e.idx < 0 ? 0 : e.recibe === e.idx ? .2 : e.apretado === e.idx ? .15 : e.sel ? .135 : e.encima === e.idx ? .055 : 0; Behavior on opacity { enabled: e.quieta; Curva { dura: 160 } } }
    Item { id: marcoIcono; width: e.ic; height: e.ic; x: e.es === 0 ? 18 : (e.width - width) / 2; y: e.es === 0 ? (e.height - height) / 2 : e.es === 1 ? 10 : 2
        transform: Scale { origin.x: marcoIcono.width / 2; origin.y: marcoIcono.height / 2; xScale: e.crece; yScale: e.crece }
        scale: e.idx < 0 ? 1 : e.recibe === e.idx ? 1.12 : e.apretado === e.idx ? .95 : 1; Behavior on scale { enabled: e.quieta; Curva { dura: 220 } }
        Image { anchors.fill: parent; source: e.icono && (foto.status !== Image.Ready || !e.mini) ? "image://ico/" + e.icono : ""; sourceSize: Qt.size(e.es === 2 ? 72 : e.ic, e.es === 2 ? 72 : e.ic); fillMode: e.es === 2 ? Image.Pad : Image.Stretch; opacity: 1 - foto.opacity }
        Image { id: foto; anchors.fill: parent; asynchronous: true; source: e.mini ? "image://mini/" + e.mini : ""; sourceSize: Qt.size(e.ic, e.ic); opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { enabled: foto.status === Image.Ready; NumberAnimation { duration: 180 } } }
        Rectangle { visible: e.es === 2 && (e.sel || e.encima === e.idx); anchors.fill: parent; radius: 8; color: e.sel ? "#66277af7" : "#22ffffff"; border { width: e.sel ? 2 : 0; color: Tema.azul } }
        Simbolo { visible: e.es > 0 && foto.status === Image.Ready && e.mini.endsWith("|2"); anchors { left: parent.left; bottom: parent.bottom; margins: 4 } text: "play_circle"; tam: e.es === 2 ? 22 : 17; lleno: true } }
    Text { visible: e.es === 2 && !e.mini; anchors { bottom: parent.bottom; bottomMargin: 9; horizontalCenter: parent.horizontalCenter } width: parent.width - 16; opacity: e.editando === e.idx ? 0 : 1; text: e.nombre; color: Tema.texto; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignHCenter; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 12 } }
    Column { visible: e.es === 0; x: 74; width: parent.width - x - 48; anchors.verticalCenter: parent.verticalCenter; spacing: 3
        Text { width: parent.width; text: e.nombre; opacity: e.editando === e.idx ? 0 : 1; color: Tema.texto; elide: Text.ElideMiddle; textFormat: Text.PlainText; maximumLineCount: 1; font { family: Tema.letra; pixelSize: 15 } }
        Text { width: parent.width; text: e.sub; color: Tema.tenue; elide: Text.ElideRight; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 12 } } }
    Simbolo { visible: e.es === 0 && e.dir; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: "chevron_right"; tam: 20; color: "#5c5c5f" }
    Column { visible: e.es === 1; y: e.ic + 16; width: parent.width
        Text { width: parent.width; opacity: e.editando === e.idx ? 0 : 1; text: e.corto; color: Tema.texto; horizontalAlignment: Text.AlignHCenter; textFormat: Text.PlainText; maximumLineCount: 2; lineHeight: 1.0; font { family: Tema.letra; pixelSize: 14 } }
        Text { topPadding: 2; width: parent.width; text: e.sub; color: Tema.tenue; horizontalAlignment: Text.AlignHCenter; font { family: Tema.letra; pixelSize: 11 } }
        Text { width: parent.width - 16; x: 8; text: e.sub2; color: Tema.tenue; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 11 } } }
}
