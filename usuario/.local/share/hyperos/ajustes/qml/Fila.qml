// Una fila de ajuste. Vive dentro de una Tarjeta; el orden y las esquinas los saca de su posicion
import QtQuick
import QtQuick.Window
import "."
Item { id: f
    property string titulo; property string sub; property string valor; property string clave     // clave: para el buscador
    property string glifo; property string cuadro; property string app                                // icono suelto, en cuadro de color o de aplicacion
    property bool flecha: false; property bool doble: false; property bool activa: true; property bool toque: flecha || doble; property bool lista: false; property bool enlace: false; property bool rojo: false; property bool azul: false; property bool fija: false
    property color tono: "#b9b9bb"; property color tinte: azul ? "white" : enlace ? Tema.enlace : rojo ? "#ff5a50" : Tema.texto; property int lineas: 2; property int mas: 0; property alias derecha: der.data; property Component dibujo: null; property alias globo: chapa.text
    signal toca()
    readonly property bool primera: y < 1; readonly property bool ultima: parent ? y + height > parent.height - 1 : true
    property real ra: lista ? 0 : primera ? Tema.radio : 0; property real rb: lista ? 0 : ultima ? Tema.radio : 0
    readonly property int margenIz: 14 + (cuadro || app ? 38 : glifo ? 33 : 0); property int margen: margenIz
    width: parent ? parent.width : 0; implicitHeight: Math.max(Tema.fila, Math.ceil(textos.height) + 25) + mas; opacity: activa ? 1 : .42
    activeFocusOnTab: activa && toque
    property var teclas: null                                                                          // (evento) => true si la fila la uso
    Keys.onPressed: e => { if (teclas && teclas(e)) { e.accepted = true; return } if (toque && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)) { e.accepted = true; f.toca() } }
    Rectangle { id: velo; anchors.fill: parent; topLeftRadius: f.ra; topRightRadius: f.ra; bottomLeftRadius: f.rb; bottomRightRadius: f.rb; color: "white"; opacity: m.pressed ? .1 : m.containsMouse ? .035 : 0; Behavior on opacity { Curva { dura: m.pressed ? 110 : 240 } } }
    Rectangle { id: luz; anchors.fill: parent; topLeftRadius: f.ra; topRightRadius: f.ra; bottomLeftRadius: f.rb; bottomRightRadius: f.rb; color: Tema.azul; opacity: 0; visible: opacity > 0 }
    function resalta() { brillo.restart() }
    property real eco: 0; function confirma() { if (!Tema.quieto) aviso.restart() } NumberAnimation { id: aviso; target: f; property: "eco"; from: 1; to: 0; duration: 900 * Tema.lento; easing.type: Easing.InOutQuad }   // el valor recien elegido se apaga despacio
    SequentialAnimation { id: brillo; Curva { target: luz; property: "opacity"; to: .5; dura: 260 } PauseAnimation { duration: 420 } Curva { target: luz; property: "opacity"; to: 0; dura: 900 } }
    Rectangle { anchors.fill: parent; anchors.margins: 1; topLeftRadius: f.ra; topRightRadius: f.ra; bottomLeftRadius: f.rb; bottomRightRadius: f.rb; color: "transparent"; border { width: 2; color: f.azul ? "white" : Tema.desliza } visible: f.activeFocus && Tema.teclado }
    Loader { active: f.glifo !== "" || f.cuadro !== "" || f.app !== ""; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -f.mas / 2 } x: 14; sourceComponent: f.dibujo ? f.dibujo : f.app ? deApp : f.cuadro ? enCuadro : suelto }
    // las ondas del Wi-Fi que faltan se ven tenues, como en la tableta
    Component { id: suelto; Muda { width: 22; x: -1; text: f.glifo; tam: 21; lleno: true; color: f.azul ? "white" : f.enlace ? Tema.enlace : f.tono; Simbolo { visible: f.glifo.startsWith("wifi_"); width: 22; text: "wifi"; tam: 21; lleno: true; color: f.azul ? "white" : "#b9b9bb"; opacity: .3 } } }
    Component { id: enCuadro; Cuadro { glifo: f.glifo; color: f.cuadro } }
    Component { id: deApp; Image { width: 26; height: 26; sourceSize: Qt.size(26, 26); asynchronous: true; source: "image://app/" + encodeURIComponent(f.app) } }
    Column { id: textos; anchors { left: parent.left; leftMargin: f.margen; right: val.left; rightMargin: val.text ? 14 : 8; verticalCenter: parent.verticalCenter; verticalCenterOffset: -f.mas / 2 } spacing: 0
        Row { width: parent.width; spacing: 7
            Text { width: chapa.text ? Math.min(Math.ceil(Tema.m16.advanceWidth(f.titulo)) + 2, parent.width - chapa.width - 15) : parent.width; text: f.titulo; color: f.tinte; textFormat: Text.PlainText; wrapMode: Text.WordWrap; maximumLineCount: f.lineas; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 16 } }
            Rectangle { visible: chapa.text !== ""; anchors.verticalCenter: parent.verticalCenter; width: chapa.width + 8; height: 14; radius: 4; color: "transparent"; border { width: 1; color: chapa.color } Text { id: chapa; anchors.centerIn: parent; color: f.azul ? "#c4def7" : "#8c8c8c"; font { family: Tema.letra; pixelSize: 9; weight: Font.Medium } } } }
        Text { visible: text !== ""; width: parent.width; text: f.sub; color: f.azul ? "#a9d3f8" : Tema.tenue; textFormat: Text.PlainText; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 13 } } }
    Text { id: val; anchors { right: der.left; rightMargin: f.valor && (f.flecha || f.doble || der.width > 0) ? 6 : 0; verticalCenter: parent.verticalCenter; verticalCenterOffset: -f.mas / 2 } width: f.valor ? Math.min(f.fija ? implicitWidth : Math.ceil(Tema.m14.advanceWidth(f.valor)) + 2, f.width * .46) : 0; text: f.valor; color: f.azul ? "#d4e8fb" : f.eco > 0 ? Qt.tint(Tema.tenue, Qt.rgba(.29, .54, 1, f.eco)) : Tema.tenue; textFormat: Text.PlainText; horizontalAlignment: Text.AlignRight; wrapMode: f.fija ? Text.WrapAnywhere : Text.WordWrap; maximumLineCount: f.fija ? 8 : 2; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 14 } }
    Row { id: der; z: 2; anchors { right: fin.left; verticalCenter: parent.verticalCenter; verticalCenterOffset: -f.mas / 2 } spacing: 8 }
    Item { id: fin; anchors { right: parent.right; rightMargin: f.flecha || f.doble ? 9 : 14; verticalCenter: parent.verticalCenter; verticalCenterOffset: -f.mas / 2 } width: f.flecha || f.doble ? 16 : 0; height: 20
        Simbolo { visible: f.flecha; anchors.centerIn: parent; text: "chevron_right"; tam: 20; color: f.azul ? "white" : "#77777a" } Simbolo { visible: f.doble; anchors.centerIn: parent; text: "unfold_more"; tam: 18; color: "#77777a" } }
    MouseArea { id: m; z: 1; anchors.fill: parent; enabled: f.activa && f.toque; hoverEnabled: true; onPressed: Tema.teclado = false; onClicked: { f.forceActiveFocus(Qt.MouseFocusReason); f.toca() } }
}
