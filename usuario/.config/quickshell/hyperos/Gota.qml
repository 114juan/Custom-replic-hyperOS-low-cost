// Lo que se despliega desde la barra sin tapar la pantalla: la tarjeta de lo que suena (nace de su pastilla) y el menu de la ventana (nace de los tres puntos).
// Una sola ventana, siempre viva y vacia en reposo (ver Isla.qml)
import Quickshell
import QtQuick
PanelWindow {
    id: g
    property var e; property var vista; property string modo: ""; property bool abierta: false; property bool entera: false   // entera: la ventana activa ya ocupa toda la pantalla
    signal ajustes(string s); signal ventana(string que); signal vigila(bool si); signal suya(var media)
    property string luego: ""; signal recogida(string orden)   // lo que espera a que esto se recoja: la foto de la pantalla no debe llevarlo puesto
    readonly property int ancho: screen ? screen.width : 1366; readonly property bool viva: abierta || k.val > .002
    function abre(m) { if (abierta && modo === m) { cierra(); return } if (viva && modo !== m) return; modo = m; if (m === "media") { e.vuela = true; e.tarjeta = true } abierta = true; vigila(true); med.nombre = "barra " + m; med.empieza() }
    function cierra() { if (!abierta) return; abierta = false; e.tarjeta = false; vigila(false) }
    // un clic en cualquier otro sitio la recoge (lo avisa el ayudante; el clic llega igual a su ventana)
    function toque(x, y) { if (abierta && !(x >= caja.x && x <= caja.x + caja.width && y >= caja.y && y <= caja.y + caja.height) && !(y < Tema.barra && zonaPropia(x))) cierra() }
    function zonaPropia(x) { return modo === "media" ? x >= de.x - 4 && x <= de.x + de.width + 4 : Math.abs(x - ancho / 2) < 44 }
    anchors { top: true; left: true } margins.top: viva ? 0 : -400; implicitWidth: ancho / 2 + 330; implicitHeight: 214
    exclusionMode: ExclusionMode.Ignore; aboveWindows: true; focusable: false; color: "transparent"
    // quieta solo escucha su caja; moviendose tiene que caber todo el recorrido (en X11 el recorte tambien corta el dibujo)
    mask: Region { x: !g.viva ? 0 : k.running ? 0 : Math.floor(caja.x) - 1; y: 0; width: !g.viva ? 1 : k.running ? g.implicitWidth : caja.width + 2; height: !g.viva ? 1 : k.running ? g.implicitHeight : caja.y + caja.height + 2 }
    Medidor { id: med; limite: 460 }
    Suave { id: k; meta: g.abierta ? 1 : 0; dur: .46; durBaja: .34; onLlego: if (val === 0) { g.e.vuela = false; g.modo = ""; if (g.luego) { const o = g.luego; g.luego = ""; quieta.restart(); quieta.orden = o } } }
    onLuegoChanged: if (luego && !abierta) { k.durBaja = .17; k.arranca() } else k.durBaja = .34
    Timer { id: quieta; property string orden; interval: 34; onTriggered: g.recogida(orden) }
    Suave { id: luz; meta: g.abierta && k.val > .55 ? 1 : 0; dur: .7; durBaja: .2 }
    Connections { target: g.e; function onMediaChanged() { if (!g.e.media && g.modo === "media") g.cierra() } }
    readonly property bool media: modo === "media"; readonly property real v: k.val
    // de donde sale y a donde va
    readonly property rect de: media ? Qt.rect(vista ? vista.pastillaX : 80, vista ? vista.pastillaY : 4, 82, 23) : Qt.rect(ancho / 2 - 14, Tema.barra / 2 - 5, 28, 10)
    readonly property rect a: media ? Qt.rect((ancho - 614) / 2, 10, 614, 183) : Qt.rect((ancho - 332) / 2, 8, 332, 76)
    function m_(x, y) { return x + (y - x) * v } function turno(i) { return Math.max(0, Math.min(1, (v - .42 - .07 * i) / .3)) }
    Item {
        id: caja; visible: g.viva; x: g.m_(g.de.x, g.a.x); y: g.m_(g.de.y, g.a.y); width: g.m_(g.de.width, g.a.width); height: g.m_(g.de.height, g.a.height)
        opacity: g.media ? 1 : Math.min(1, g.v * 3)
        ShaderEffect { anchors.fill: parent; property vector2d tam: Qt.vector2d(width, height); property color uno: g.e.brillo; property color dos: g.e.brillo2; Behavior on uno { ColorAnimation { duration: 420 } } Behavior on dos { ColorAnimation { duration: 420 } } property real radio: Math.min(height / 2, g.m_(g.de.height / 2, g.media ? 32 : 26)); property real luz: g.media ? luz.val : 0; property real opaco: .3 + .66 * Math.min(1, g.v * 2); fragmentShader: "brillo.frag.qsb" }
        MouseArea { anchors.fill: parent }
        // ---- lo que suena
        Item { anchors.fill: parent; visible: g.media
            Miniatu { x: g.m_(11, 16); y: g.m_(4.5, 16); width: g.m_(20, 56); height: g.m_(14, 56); radio: g.m_(3.5, 10); nitidez: 224; url: g.e.media ? g.e.media.trackArtUrl : "" }
            Ondas { x: parent.width - 26; y: (g.de.height - height) / 2; opacity: 1 - Math.min(1, g.v * 4); visible: opacity > 0; fase: g.e.fase; viva: g.e.suena; color: g.e.onda }
            Musica { id: mus; anchors.fill: parent; enChapa: true; visible: g.v > .4; media: g.e.media; corre: g.abierta && g.v > .98; turno: g.turno; onToca: { g.cierra(); g.suya(media) } onSalida: { g.cierra(); g.ajustes("sonido") } }
        }
        // ---- la ventana: media pantalla, entera y cerrar, como el menu de los tres puntos de la tablet
        Row { anchors.centerIn: parent; visible: !g.media; spacing: 4
            Repeater { model: [["izquierda", "splitscreen_left", "Izquierda"], ["entera", g.entera ? "close_fullscreen" : "fullscreen", g.entera ? "Restaurar" : "Maximizar"], ["derecha", "splitscreen_right", "Derecha"], ["cierra", "close", "Cerrar"]]
                Item { id: op; required property var modelData; required property int index; readonly property real q: g.turno(index); width: 76; height: 60; opacity: q; transform: Translate { y: -8 * (1 - op.q) } scale: ho.val; Hunde { id: ho; zona: zo; a: .92 } layer { enabled: ho.val !== 1; smooth: true }
                    Rectangle { anchors.fill: parent; radius: 18; color: "white"; opacity: zo.containsMouse ? .09 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
                    Simbolo { anchors.horizontalCenter: parent.horizontalCenter; y: 8; tam: 24; lleno: false; text: op.modelData[1]; color: op.index === 3 ? "#ff6b63" : Tema.texto }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 38; text: op.modelData[2]; color: Tema.tenue; font { family: Tema.letra; pixelSize: 11 } }
                    MouseArea { id: zo; anchors.fill: parent; hoverEnabled: true; onClicked: { g.cierra(); g.ventana(op.modelData[0]) } } } } }
    }
}
