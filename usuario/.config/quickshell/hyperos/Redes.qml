// Redes Wi-Fi sin salir del centro de control: la ficha crece hasta ser la lista. El icono y el titulo no se mueven de su sitio.
import Quickshell
import Quickshell.Networking
import QtQuick
Item {
    id: r
    property bool abierta: false; property bool vivo: false; property real velo: 1; property var wifi: null; property Item ficha: null; property real x0: 0; property real y0: 0
    signal vuelve(); signal ajustes()
    // el banco de pruebas usa redes inventadas: nunca toca la conexion real
    readonly property bool ensayo: Quickshell.env("HYPER_ENSAYO") === "1"; property bool fingido: true
    readonly property bool on: ensayo ? fingido : Networking.wifiEnabled
    readonly property var todas: !on ? [] : ensayo ? falsas.lista : wifi ? wifi.networks.values : []
    readonly property var actual: todas.find(x => x.connected) || null
    function pon(x) { if (ensayo) fingido = x; else Networking.wifiEnabled = x }
    readonly property real k: kk.val; readonly property bool moviendo: kk.running
    Suave { id: kk; meta: r.abierta ? 1 : 0; dur: .44; durBaja: .34 }
    visible: k > 0 && velo > .004; opacity: velo; anchors.fill: parent
    property var lista: []; property string pide: ""; property string fallo: ""; property int sel: -1
    function barras(x) { return x.signalStrength > .66 ? 3 : x.signalStrength > .33 ? 2 : 1 }
    function peso(x) { return (x.connected ? 100 : 0) + (x.state === ConnectionState.Connecting ? 50 : 0) + (x.known ? 10 : 0) + barras(x) }
    function ordena() {
        const v = todas.filter(x => x.name), d = lista.map(x => x.id)
        const pos = x => { const i = d.indexOf(x.name); return i < 0 ? 999 : i }
        lista = v.map(x => ({ id: x.name, red: x })).sort((a, b) => peso(b.red) - peso(a.red) || pos(a.red) - pos(b.red))
    }
    onTodasChanged: if (abierta) calma.start()
    onActualChanged: if (abierta) ordena()
    Timer { id: calma; interval: r.lista.length ? 900 : 60; onTriggered: r.ordena() }   // las busquedas cambian mucho: se reordena como mucho una vez por segundo
    Timer { running: r.abierta && r.on && !r.moviendo && !r.ensayo; interval: 60; onTriggered: if (r.wifi) r.wifi.scannerEnabled = true }   // la busqueda empieza cuando la tarjeta ya esta quieta
    onAbiertaChanged: { pide = ""; fallo = ""; sel = -1; if (abierta) { ordena(); lv.positionViewAtBeginning(); teclas.forceActiveFocus() } else if (!ensayo && wifi) wifi.scannerEnabled = false }
    onVivoChanged: if (!vivo && !ensayo && wifi) wifi.scannerEnabled = false
    function cierra() { kk.salta(0) }
    function abiertaSinClave(x) { return x.security === WifiSecurityType.Open || x.security === WifiSecurityType.Owe }
    function deEmpresa(x) { return [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Leap, WifiSecurityType.DynamicWep].includes(x.security) }
    function toca(e, i) {
        if (!e) return; const x = e.red; sel = i; fallo = ""
        if (x.connected || x.state === ConnectionState.Connecting) { pide = ""; return }
        if (deEmpresa(x) && !x.known) { ajustes(); return }
        if (x.known || abiertaSinClave(x)) { pide = ""; teclas.forceActiveFocus(); x.connect() } else pide = pide === e.id ? "" : e.id
        if (!pide) teclas.forceActiveFocus()
    }
    Item { id: teclas; Keys.onPressed: e => { const t = e.key, n = r.lista.length; e.accepted = true
        if (t === Qt.Key_Escape || t === Qt.Key_Backspace || t === Qt.Key_Left) r.vuelve()
        else if (t === Qt.Key_Down || t === Qt.Key_Tab) { r.sel = Math.min(n - 1, r.sel + 1); lv.positionViewAtIndex(r.sel, ListView.Contain) }
        else if (t === Qt.Key_Up || t === Qt.Key_Backtab) { r.sel = Math.max(0, r.sel - 1); lv.positionViewAtIndex(r.sel, ListView.Contain) }
        else if ((t === Qt.Key_Return || t === Qt.Key_Enter || t === Qt.Key_Space) && r.sel >= 0) r.toca(r.lista[r.sel], r.sel) } }
    function mezcla(a, b, q) { return Qt.rgba(a.r + (b.r - a.r) * q, a.g + (b.g - a.g) * q, a.b + (b.b - a.b) * q, 1) }
    Rectangle {
        id: caja; clip: true
        readonly property real alto: 72 + (r.on ? Math.max(108, Math.min(7, r.lista.length) * 56 + (r.pide ? 56 : 0)) : 108) + 52
        readonly property real suAlto: Math.min(alto, 72 + 7 * 56 + 52); Suave { id: ah; meta: caja.suAlto; vale: r.k === 1; dur: .32 }
        x: r.x0; y: r.y0; width: 172 + 186 * r.k; height: 72 + (ah.val - 72) * r.k; radius: 24
        color: r.mezcla(r.on ? Tema.claro : Tema.boton, Qt.color("#111112"), Math.min(1, r.k * 1.7))
        MouseArea { anchors.fill: parent }
        readonly property real dentro: Math.max(0, Math.min(1, r.k * 2.4 - 1.1))
        Simbolo { x: 17; y: 36 - height / 2; text: r.on ? "wifi" : "wifi_off"; tam: 28; color: r.on ? Tema.azul : Tema.texto }
        Column { x: 56; y: 36 - height / 2; width: 104; opacity: 1 - Math.min(1, r.k * 3); visible: opacity > 0   // el texto de la ficha
            Text { width: parent.width; elide: Text.ElideRight; text: r.ficha ? r.ficha.titulo : ""; color: r.on ? "#1a1a1a" : Tema.texto; font { family: Tema.letra; pixelSize: 14; weight: Font.Medium } }
            Text { width: parent.width; elide: Text.ElideRight; text: r.ficha ? r.ficha.sub : ""; color: r.on ? "#707074" : Tema.tenue; font { family: Tema.letra; pixelSize: 12 } } }
        Item {
            width: 358; height: ah.val; opacity: caja.dentro; visible: opacity > 0
            Text { x: 56; y: 36 - height / 2; text: "Wi-Fi"; color: Tema.texto; font { family: Tema.letra; pixelSize: 17; weight: Font.Medium } }
            Rectangle { x: 358 - 66; y: 23; width: 48; height: 27; radius: 13.5; color: r.on ? Tema.azul : "#3a3a3d"; Behavior on color { ColorAnimation { duration: 200 } }
                Rectangle { y: 3.5; readonly property real mas: 7 * Math.sin(Math.PI * Math.max(0, Math.min(1, bola.val))); x: 3.5 + 21 * bola.val - mas * bola.val; width: 20 + mas; height: 20; radius: 10; color: "#ffffff"; Suave { id: bola; meta: r.on ? 1 : 0; dur: .26 } }
                MouseArea { anchors { fill: parent; margins: -10 } onClicked: { r.pide = ""; r.pon(!r.on) } } }
            Text { visible: !r.on || !r.lista.length; anchors.horizontalCenter: parent.horizontalCenter; y: 112; text: r.on ? "Buscando redes…" : "El Wi-Fi está apagado"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 14 } }
            ListView {
                id: lv; x: 10; y: 72; width: 338; height: ah.val - 124; clip: contentHeight > height + 1; boundsBehavior: Flickable.StopAtBounds; visible: r.on; cacheBuffer: 400
                model: Modelo { lista: r.lista }
                add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 240 } }
                remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 160 } }
                move: Transition { Curva { property: "y"; duration: 420 } NumberAnimation { property: "opacity"; to: 1; duration: 160 } }
                displaced: Transition { Curva { property: "y"; duration: 420 } NumberAnimation { property: "opacity"; to: 1; duration: 160 } }
                delegate: Item {
                    id: f; required property var modelData; required property int index; readonly property var red: modelData.red; readonly property bool suya: red ? red.connected : false
                    readonly property bool conecta: !!red && red.state === ConnectionState.Connecting; readonly property bool clave: r.pide === modelData.id; readonly property real q: cl.val; Suave { id: cl; meta: f.clave ? 1 : 0; dur: .32 }
                    width: 338; height: 56 + 56 * q
                    onClaveChanged: if (clave) { campo.text = ""; campo.echoMode = TextInput.Password; campo.forceActiveFocus(); if (index > 5) lv.positionViewAtIndex(index, ListView.Contain) }
                    Connections { target: f.red; ignoreUnknownSignals: true; function onConnectionFailed(m) { if (!r.abierta) return; r.sel = f.index; if (r.abiertaSinClave(f.red)) { r.fallo = f.modelData.id; return } r.pide = f.modelData.id; r.fallo = f.modelData.id } }
                    Rectangle { anchors { fill: parent; topMargin: 2; bottomMargin: 2 } radius: 16; clip: cl.running; color: f.suya ? Tema.azul : f.clave ? "#1f1f21" : r.sel === f.index || fm.containsMouse ? "#232325" : "transparent"; Behavior on color { ColorAnimation { duration: 180 } }
                        Hunde { id: fh; zona: fm; a: .98 } scale: fh.val; layer { enabled: fh.val !== 1; smooth: true }
                        MouseArea { id: fm; width: parent.width; height: 52; hoverEnabled: true; onClicked: r.toca(f.modelData, f.index) }
                        Simbolo { x: 12; y: 26 - height / 2; tam: 23; text: "wifi"; opacity: .26; visible: !!f.red && r.barras(f.red) < 3 }   // la señal que falta, en tenue
                        Simbolo { x: 12; y: 26 - height / 2; tam: 23; text: !f.red ? "" : ["wifi_1_bar", "wifi_2_bar", "wifi"][r.barras(f.red) - 1]; color: Tema.texto }
                        Column { x: 48; y: 26 - height / 2; width: 238
                            Text { width: parent.width; elide: Text.ElideRight; text: f.modelData.id; textFormat: Text.PlainText; color: Tema.texto; font { family: Tema.letra; pixelSize: 15 } }
                            Text { width: parent.width; elide: Text.ElideRight; visible: text !== ""; color: f.suya ? "#d6e6ff" : r.fallo === f.modelData.id ? "#ff8a80" : Tema.tenue; font { family: Tema.letra; pixelSize: 12 }
                                text: f.suya ? "Conectado" : f.conecta ? "Conectando…" : r.fallo === f.modelData.id ? (f.clave ? "La contraseña no es correcta" : "No se pudo conectar") : f.red && f.red.known ? "Guardada" : "" } }
                        Simbolo { x: 302; y: 26 - height / 2; tam: 18; text: f.conecta ? "progress_activity" : f.suya || f.red && r.abiertaSinClave(f.red) ? "" : "lock"; color: f.conecta ? Tema.texto : "#7c7c80"
                            id: gira; property real giro: 0; rotation: f.conecta ? giro : 0; NumberAnimation on giro { running: f.conecta && r.abierta; from: 0; to: 360; duration: 900; loops: Animation.Infinite } layer { enabled: f.conecta; smooth: true } }
                        Simbolo { x: 302; y: 26 - height / 2; tam: 18; text: "check"; visible: vis.val > 0; opacity: Math.min(1, vis.val * 1.6); scale: .45 + .55 * vis.val; Suave { id: vis; meta: f.suya ? 1 : 0; dur: .34; durBaja: .14; vale: r.abierta } }
                        Rectangle { x: 10; y: 54; width: 318; height: 42; radius: 13; color: "#0b0b0c"; border { width: campo.activeFocus ? 1.5 : 0; color: Tema.azul } opacity: Math.max(0, f.q * 2 - 1); visible: opacity > 0
                            TextInput { id: campo; anchors { fill: parent; leftMargin: 14; rightMargin: 84 } verticalAlignment: TextInput.AlignVCenter; color: Tema.texto; cursorDelegate: Cursor {} clip: true; font { family: Tema.letra; pixelSize: 15 } echoMode: TextInput.Password; passwordCharacter: "•"
                                Text { visible: !campo.text; anchors.verticalCenter: parent.verticalCenter; text: "Contraseña"; color: Tema.tenue; font: campo.font }
                                onTextEdited: r.fallo = ""
                                function manda() { if (text.length < 8) { r.fallo = ""; return } const p = text; text = ""; r.pide = ""; teclas.forceActiveFocus(); f.red.connectWithPsk(p) }
                                Keys.onPressed: e => { if (e.key === Qt.Key_Escape) { r.pide = ""; teclas.forceActiveFocus(); e.accepted = true } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { manda(); e.accepted = true } } }
                            Vivo { x: 246; y: 21 - height / 2; tam: 20; icono: "visibility"; otro: "visibility_off"; tachado: campo.echoMode !== TextInput.Password; color: Tema.tenue; MouseArea { anchors { fill: parent; margins: -7 } onClicked: campo.echoMode = campo.echoMode === TextInput.Password ? TextInput.Normal : TextInput.Password } }
                            Rectangle { x: 280; y: 6; width: 30; height: 30; radius: 15; color: campo.text.length >= 8 ? Tema.azul : "#2c2c2e"; Behavior on color { ColorAnimation { duration: 160 } } Hunde { id: hm; zona: mm; a: .88 } scale: hm.val; layer { enabled: hm.val !== 1; smooth: true }
                                Simbolo { anchors.centerIn: parent; tam: 18; text: "arrow_forward"; color: Tema.texto } MouseArea { id: mm; anchors { fill: parent; margins: -5 } onClicked: campo.manda() } } } } } }
            Rectangle { x: 10; y: ah.val - 46; width: 338; height: 38; radius: 14; color: mj.containsMouse ? "#232325" : "transparent"; Behavior on color { ColorAnimation { duration: 160 } }
                Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Más ajustes"; color: "#6aa5ff"; font { family: Tema.letra; pixelSize: 14 } }
                Simbolo { x: 302; anchors.verticalCenter: parent.verticalCenter; tam: 18; text: "chevron_right"; color: "#7c7c80" }
                MouseArea { id: mj; anchors.fill: parent; hoverEnabled: true; onClicked: r.ajustes() } }
        }
    }
    QtObject {
        id: falsas; property var lista: []
        property Component una: Component { QtObject { id: u; property string name; property real signalStrength: .5; property int security: WifiSecurityType.Wpa2Psk; property bool known: false; property bool connected: false; property int state: ConnectionState.Disconnected; signal connectionFailed(int m); property string p: ""; property bool prueba: false
            function connect() { prueba = false; state = ConnectionState.Connecting; reloj.restart() } function connectWithPsk(x) { p = x; prueba = true; state = ConnectionState.Connecting; reloj.restart() }
            property Timer reloj: Timer { interval: 1400; onTriggered: { if (u.prueba && u.p !== "correcta") { u.state = ConnectionState.Disconnected; u.connectionFailed(ConnectionFailReason.NoSecrets); return } for (const x of falsas.lista) { x.connected = false; x.state = ConnectionState.Disconnected } u.known = true; u.state = ConnectionState.Connected; u.connected = true; falsas.lista = falsas.lista.slice() } } } }
    }
    Component.onCompleted: if (ensayo) falsas.lista = [["Casa Ejemplo", .9, 1], ["Vecindario", .8, 0], ["Teléfono de prueba", .5, 2], ["Cafetería abierta", .45, 3], ["Oficina", .4, 0], ["Vecindario 5G", .3, 0], ["Una red con un nombre francamente largo para probar", .25, 0], ["Impresora", .2, 0], ["Taller", .15, 0]].map(v => falsas.una.createObject(r, { name: v[0], signalStrength: v[1], known: v[2] === 1 || v[2] === 2, connected: v[2] === 1, state: v[2] === 1 ? ConnectionState.Connected : ConnectionState.Disconnected, security: v[2] === 3 ? WifiSecurityType.Open : WifiSecurityType.Wpa2Psk }))
}
