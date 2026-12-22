// Una sola ventana opaca y siempre lista (fuera de la pantalla) para todas las capas: asi va a 60 cuadros
import Quickshell
import QtQuick
PanelWindow {
    id: e
    property bool fuera: true; property bool vivo: false; property string modo: ""; property string antes: ""
    property int nfoto: 0; property int cuadro: 0; property int pintados: 0; property int cierre: 400; property bool quieto: false; property bool llano: false   // llano: el fondo no retrocede (app en ventana)
    readonly property int ancho: screen ? screen.width : 1366; readonly property int alto: screen ? screen.height : 768
    readonly property string dir: "file://" + Quickshell.env("XDG_RUNTIME_DIR") + "/hyperos/"
    readonly property bool plano: llano && modo === "abre" || modo === "emojis" || modo === "captura" || modo === "recorte" || modo === "copias" || modo === "menu" || modo === "mitad"
    // la barra de estado no se va: en el cajon, en Recientes y al abrir apps sigue arriba, como en la tablet
    property bool llena: false   // hay algo a pantalla completa: en la foto no hay barra
    readonly property bool conBarra: !llena && (modo === "cajon" || modo === "recientes" || modo === "abre"); property var estado   // estado: lo que cuenta la barra
    property bool hayLinea: true; readonly property vector4d linea: hayLinea ? Qt.vector4d((ancho / 2 - 233) / ancho, (alto - 14) / alto, (ancho / 2 + 233) / ancho, (alto - 3) / alto) : Qt.vector4d(0, 0, 0, 0)   // donde esta la linea de gestos en la foto
    property var hueco: null; property alias foto: img; default property alias capas: escena.data
    signal foco(bool dar); signal lista(); signal retirada()
    // solo cambia de sitio, nunca de tamano: anclada tambien abajo pasaba un instante por 3768 px de alto y se veia estirada
    anchors { top: true; left: true } implicitWidth: ancho; implicitHeight: alto; margins.top: ayudante || fuera ? 3000 : 0
    property bool ayudante: false; onFueraChanged: if (ayudante) mueve(!fuera)   // la mueve hyper-ventanas de un golpe; si no estuviera, lo hace Quickshell (con algun tiron)
    signal mueve(bool dentro); signal comprueba(); property bool mirando: false
    exclusionMode: ExclusionMode.Ignore; aboveWindows: true; focusable: true; surfaceFormat.opaque: true; color: "black"
    function prepara(k, m) { calienta.stop(); retira.stop(); if (vacia.running) { vacia.stop(); retirada() } pintados = 0; mirando = false; nfoto = k; antes = ""; modo = m; vivo = false; cuadro = 0; prep.running = true }
    // ya esta en pantalla: pasa de una capa a otra sin volver a empezar
    function cambia(m) { retira.stop(); if (modo !== m) { antes = modo; olvida.restart(); med.nombre = modo + " a " + m; med.empieza() } modo = m; if (prep.running) return; vivo = true; e.lista(); if (m !== "recientes" && m !== "captura") e.foco(true) }
    function cierra(ms) { if (!vivo && !prep.running) return; prep.running = false; vivo = false; sal.nombre = "cierre " + modo; sal.empieza(); retira.interval = (ms || cierre) * Tema.lento; retira.restart(); if (modo !== "recientes" && modo !== "captura") e.foco(false) }
    // la capa ha terminado justo ahora: se retira sin esperar
    function ya() { if (retira.running) { retira.interval = 1; retira.restart() } }
    Timer { id: olvida; interval: 480 * Tema.lento; onTriggered: e.antes = "" }
    Timer { id: retira; onTriggered: { e.fuera = true; vacia.restart() } }
    // primero se va y despues se vacia: al reves se veia un destello negro
    Timer { id: vacia; interval: 150; onTriggered: { e.modo = ""; e.antes = ""; e.retirada() } }
    // entra cuando la foto esta pintada de verdad (2 cuadros entregados), no tras un tiempo: con el equipo cargado entraba vacio y se veia negro
    Connections { target: fondo.Window.window; enabled: prep.running; function onFrameSwapped() { e.pintados++ } }
    FrameAnimation { id: prep; onTriggered: { e.cuadro++; if (e.pintados >= 1 && !e.mirando) e.mira() } onRunningChanged: if (running) { tope.interval = 60; tope.restart() } }
    // hyper-ventanas confirma que lo dibujado es la foto de ahora (contesta "ve" en 0-20 ms); si no contestara, se entra igual a los 200 ms
    function mira() { if (!ayudante || modo === "recientes") { entra(); return } mirando = true; tope.interval = 200; tope.restart(); comprueba() }
    Timer { id: tope; interval: 60; onTriggered: if (prep.running) { if (e.mirando) e.entra(); else e.mira() } }   // por reloj: fuera de la pantalla el servidor puede dejar de entregar cuadros
    function entra() { if (!prep.running) return; tope.stop(); mirando = false; fuera = false; prep.running = false; vivo = true; med.nombre = modo; med.empieza(); lista(); if (modo !== "recientes" && modo !== "captura") foco(true) }
    // al iniciar sesion dibuja cada capa una vez fuera de la pantalla: letras, iconos y sombreadores quedan ya en la grafica
    property var tibias: ["avisos", "control", "energia", "cajon", "captura", "recorte"]
    Timer { id: calienta; running: true; interval: 2600; repeat: true; onTriggered: {
        if (prep.running || !e.fuera || retira.running) { running = false; return }   // ya la estan usando
        interval = 260; const m = e.tibias.shift(); if (m) { e.modo = m; e.vivo = true } else { running = false; e.vivo = false; e.modo = "" } } }
    Medidor { id: med; limite: 700 }
    Medidor { id: sal; limite: Math.max(200, Math.min(480, retira.interval - 20)) }
    Image { id: img; visible: false; cache: false; asynchronous: false; mipmap: true; source: e.nfoto ? e.dir + "pantalla-" + e.nfoto + ".ppm" : "" }
    Image { id: bor_; visible: false; cache: false; asynchronous: false; source: e.nfoto ? e.dir + "borrosa-" + e.nfoto + ".ppm" : "" }
    Item {
        id: fondo; anchors.fill: parent
        readonly property bool vidrio: e.modo === "control" || e.modo === "avisos" || e.modo === "energia" || e.modo === "cajon" || e.modo === "abre"
        readonly property real r: rr.val; Resorte { id: rr; meta: e.vivo && !e.quieto && !e.plano ? 1 : 0; z: 1; entra: .52; sale: .34 }
        readonly property real hunde: e.modo === "recientes" ? .07 : .03
        // la pantalla retrocede y se desenfoca
        readonly property bool mezcla: vidrio && r > 0 && bor_.status === Image.Ready
        // ya quieto se guarda hecho: si no, se recalculaba entero en cada cuadro de la cascada, del desplazamiento o de una barra que se mueve
        ShaderEffect { anchors.fill: parent; layer.enabled: fondo.r === 1 && visible; visible: fondo.mezcla; property var foto: img; property var bor: bor_; property vector2d tam: Qt.vector2d(width, height); property vector2d bt: Qt.vector2d(Math.max(1, bor_.implicitWidth), Math.max(1, bor_.implicitHeight)); property real r: fondo.r; property real hunde: fondo.hunde; property real velo: .78; property color base: "#1c1c1e"; fragmentShader: "vidrio.frag.qsb" }
        Foto { id: ft; borra: e.modo === "recientes" ? e.linea : Qt.vector4d(0, 0, 0, 0); anchors.centerIn: parent; width: e.ancho * (1 - fondo.hunde * fondo.r); height: e.alto * (1 - fondo.hunde * fondo.r); src: img; radio: 36 * Math.min(1, fondo.r * 3)
            opacity: e.modo === "recientes" ? 1 - Math.min(1, fondo.r * 1.8) : 1 - fondo.r; visible: opacity > .005 && !fondo.mezcla }
        // Alt+Tab: la ventana que se despega (o vuelve) no puede verse tambien en la foto
        Rectangle { readonly property real s: 1 - fondo.hunde * fondo.r; visible: e.modo === "recientes" && e.hueco !== null && ft.visible; color: "black"; radius: visible && e.hueco.gw >= e.ancho - 2 ? 0 : 14 * s
            x: visible ? e.ancho / 2 + (e.hueco.gx - e.ancho / 2) * s : 0; y: visible ? e.alto / 2 + (e.hueco.gy - e.alto / 2) * s : 0; width: visible ? e.hueco.gw * s : 0; height: visible ? e.hueco.gh * s : 0 }
    }
    Item { id: escena; anchors.fill: parent }
    // en el cajon, Recientes y al abrir sigue arriba; en las cortinas se aparta (la hora de los avisos crece desde ella)
    FranjaVista { id: barra; width: e.ancho; e: e.estado; vale: !e.fuera; enabled: false; sinHora: e.modo === "avisos"; readonly property bool cortina: !e.llena && (e.modo === "avisos" || e.modo === "control" || e.modo === "energia")
        visible: opacity > 0 && !e.fuera || e.conBarra || cortina; property real queda: e.conBarra ? 1 : 0; Behavior on queda { enabled: e.antes !== "" && !barra.cortina; NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } } opacity: cortina ? Math.max(0, 1 - fondo.r * 2.2) : queda }
}
