import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import QtQuick
Item {
    id: c
    property bool activa: false; property bool vivo: false
    signal fuera()
    anchors.fill: parent; visible: activa
    function abre() { nav = -1; verRedes = false; redes.cierra(); lectura.restart(); teclas.forceActiveFocus() }
    Component.onCompleted: lee()
    Timer { id: lectura; interval: 850; onTriggered: c.lee() }   // despues de la animacion, para no robarle cuadros
    MouseArea { anchors.fill: parent; onClicked: if (c.verRedes) c.sinRedes(); else c.fuera() }
    property bool verRedes: false; readonly property real tapa: redes.k   // la lista de redes cubre las demas fichas
    function sinRedes() { verRedes = false; teclas.forceActiveFocus() }
    // primera mitad: solo la cabecera (crece desde la barra) y el fondo; despues cada fila aparece de arriba abajo
    component Cae: Item { id: ca; property int orden: 0; readonly property real k: ck.val; Resorte { id: ck; meta: c.vivo ? 1 : 0; retraso: 170 + Tema.turno(ca.orden); entra: .46; sale: .22 } opacity: k * Math.max(0, 1 - c.tapa * 1.8); transform: Translate { y: -14 * (1 - ca.k) } }
    property real vol: 0; property bool mudo: false; property real bri: 0.5
    property bool avion: false; property bool dnd: false; property bool noche: false; property bool graba: false; property bool micro: true; property bool despierto: false
    signal ponVol(real x); signal ponBri(real x)
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
    readonly property var red: wifi ? wifi.networks.values.find(x => x.connected) : null
    property var bt: null   // Azul
    readonly property var btCon: bt ? bt.con : null
    // modo avion: tambien apaga el Bluetooth, y al salir lo devuelve solo si estaba encendido
    property bool azulAntes: false; function azulAvion(a) { if (!bt || !bt.hay) return; if (a) { azulAntes = bt.on; if (bt.on) bt.pon(false) } else if (azulAntes) { azulAntes = false; bt.pon(true) } }
    readonly property var media: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    function corre(a, cierra) { if (cierra) c.fuera(); Quickshell.execDetached(["sh", "-c", (cierra ? "sleep 0.5; " : "") + a]) }
    // bloquear y grabar cierran el panel: antes se deja ver el gesto del icono (el total es el mismo que cerrando al momento)
    property string luego: ""; function trasGesto(a) { if (luego !== "") return; luego = a; relojGesto.restart() }
    Timer { id: relojGesto; interval: 210 * Tema.lento; onTriggered: { const a = c.luego; c.luego = ""; c.fuera(); Quickshell.execDetached(["sh", "-c", "sleep 0.3; " + a]) } }
    function lee() { estado.running = true }
    property int nav: -1
    readonly property var piezas: [f0, f1].concat(Array.from(malla.children).filter(x => x.icono !== undefined))
    function mueve(e) {
        const k = e.key; let n = nav
        if (k === Qt.Key_Escape) { c.fuera(); return }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) { if (n >= 0) piezas[n].toca(); return }
        if (k === Qt.Key_Plus || k === Qt.Key_Minus) { c.ponVol(c.vol + (k === Qt.Key_Plus ? .05 : -.05)); return }
        if (n < 0) n = 0
        else if (k === Qt.Key_Right || k === Qt.Key_Tab) n = (n + 1) % 14
        else if (k === Qt.Key_Left || k === Qt.Key_Backtab) n = (n + 13) % 14
        else if (k === Qt.Key_Down) n = n < 2 ? 2 + n * 2 : Math.min(13, n + 4)
        else if (k === Qt.Key_Up) n = n < 2 ? n : n < 6 ? (n < 4 ? 0 : 1) : n - 4
        nav = n
    }
    function mira() { if (!estado.running) estado.running = true }
    function silencia() { c.dnd = !c.dnd; c.corre("xfconf-query -c xfce4-notifyd -p /do-not-disturb -n -t bool -s " + c.dnd) }
    Process { id: estado; command: ["sh", "-c", "echo $(nmcli radio wifi) $(xfconf-query -c xfce4-notifyd -p /do-not-disturb 2>/dev/null || echo false) $(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | grep -q MUTED && echo no || echo si) $($HOME/.local/bin/hyper-graba --graba && echo si || echo no) $(xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/presentation-mode 2>/dev/null || echo false) $(grep -qs 'activo=true' $HOME/.config/hyper-ajustes/recuerdos.ini && echo si || echo no)"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim().split(" "); c.avion = p[0] !== "enabled"; c.dnd = p[1] === "true"; c.micro = p[2] === "si"; c.graba = p[3] === "si"; c.despierto = p[4] === "true"; c.noche = p[5] === "si" } } }
    Item { id: teclas; focus: true; Keys.onPressed: e => { c.mueve(e); e.accepted = true } }
    component Ficha: Rectangle { id: f; property int orden: 0; readonly property real k: fk.val; Resorte { id: fk; meta: c.vivo ? 1 : 0; retraso: 170 + Tema.turno(f.orden); entra: .46; sale: .22 } opacity: f === f0 ? (c.tapa > 0 ? 0 : k) : k * Math.max(0, 1 - c.tapa * 1.8); transform: Translate { y: -14 * (1 - f.k) } Luz { id: fl; on: f.on; raton: fm; radio: 24 } Behavior on color { enabled: !fl.visible; ColorAnimation { duration: 260 } } border { width: c.nav >= 0 && c.piezas[c.nav] === f ? 3 : 0; color: Tema.azul } property string icono; property string otro: ""; property string gesto: ""; property bool busca: false; property string titulo; property string sub; property bool on; property bool mas: false; signal toca(); signal largo(); onToca: if (otro === "") fi.haz()
        width: 172; height: 72; radius: 24; color: on ? Tema.claro : Tema.boton; Resorte { id: fp; meta: fm.pressed ? .965 : 1; z: .99; entra: .3; sale: .15 } scale: fp.val; layer { enabled: fp.val !== 1; smooth: true }
        Vivo { id: fi; anchors { left: parent.left; leftMargin: 17; verticalCenter: parent.verticalCenter } icono: f.icono; otro: f.otro; tachado: f.otro !== "" && !f.on; busca: f.busca; gesto: f.gesto; tam: 28; color: fl.claroEn(31, 36) ? Tema.azul : Tema.texto; Behavior on color { ColorAnimation { duration: 90 } } }
        Column { anchors { left: fi.right; leftMargin: 11; right: parent.right; rightMargin: f.mas ? 32 : 12; verticalCenter: parent.verticalCenter }
            Rotulo { pasea: true; width: parent.width; quieto: !c.vivo; text: f.titulo; color: fl.claroEn(94, 28) ? "#1a1a1a" : Tema.texto; Behavior on color { ColorAnimation { duration: 140 } } tam: 14; peso: Font.Medium }
            Rotulo { width: parent.width; quieto: !c.vivo; text: f.sub; color: fl.claroEn(94, 46) ? "#707074" : Tema.tenue; Behavior on color { ColorAnimation { duration: 140 } } tam: 12 } }
        MouseArea { id: fm; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => e.button === Qt.RightButton || f.mas && e.x > f.width - 40 ? f.largo() : f.toca(); onPressAndHold: f.largo() }
        Simbolo { visible: f.mas; x: f.width - 30; anchors.verticalCenter: parent.verticalCenter; text: "chevron_right"; tam: 20; color: fl.claroEn(152, 36) ? "#8a8a8e" : Tema.tenue } }
    component Redondo: Column { id: r; property bool muda: false; property string icono; property string otro: ""; property bool tachado: false; property string gesto: "late"; onToca: if (otro === "") ri.haz(); property string nombre; property bool on; property color tinte: Tema.azul; signal toca(); width: 82; spacing: 5; property int orden: 0; readonly property real k: rk.val; Resorte { id: rk; meta: c.vivo ? 1 : 0; retraso: 170 + Tema.turno(r.orden); entra: .46; sale: .22 } opacity: k * Math.max(0, 1 - c.tapa * 1.8); transform: Translate { y: -14 * (1 - r.k) }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 62; height: 62; radius: 31; border { width: c.nav >= 0 && c.piezas[c.nav] === r ? 3 : 0; color: Tema.azul } color: r.on ? Tema.claro : Tema.boton; Resorte { id: rp; meta: rm.pressed ? .94 : 1; z: .99; entra: .3; sale: .15 } scale: rp.val; layer { enabled: rp.val !== 1; smooth: true } Luz { id: rl; on: r.on; raton: rm; radio: 31 } Behavior on color { enabled: !rl.visible; ColorAnimation { duration: 260 } }
            Vivo { id: ri; anchors.centerIn: parent; icono: r.icono; muda: r.muda; otro: r.otro; tachado: r.tachado; gesto: r.gesto; onTachadoChanged: if (!tachado) haz(); tam: 27; color: r.on || rl.claro ? r.tinte : Tema.texto; Behavior on color { ColorAnimation { duration: 140 } } }
            MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; onClicked: r.toca() } }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: r.nombre; color: Tema.tenue; font { family: Tema.letra; pixelSize: 11 } } }
    MouseArea { anchors { fill: col; margins: -14 } }
    Column {
        id: col; enabled: !c.verRedes; anchors { right: parent.right; rightMargin: 34; top: parent.top; topMargin: 44 } width: 358; spacing: 14
        Item { id: cab; width: parent.width; height: 22; transformOrigin: Item.TopRight; readonly property real k: cc.val; Resorte { id: cc; meta: c.vivo ? 1 : 0; z: 1; entra: .5; sale: .3 } opacity: k; scale: .82 + .18 * k; layer { enabled: cab.k !== 1; smooth: true } transform: Translate { y: -34 * (1 - cab.k) }
            Text { text: Qt.locale("es_CO").toString(reloj.date, "dddd, d 'de' MMMM"); color: Tema.texto; font { family: Tema.letra; pixelSize: 15 } }
            Row { anchors.right: parent.right; spacing: 5; visible: UPower.onBattery && UPower.displayDevice.isLaptopBattery   // enchufado no se muestra
                Pila { anchors.verticalCenter: parent.verticalCenter; nivel: UPower.displayDevice.percentage } }
                // el porcentaje es real gracias a bateria-real.service
            SystemClock { id: reloj; precision: SystemClock.Minutes } }
        Row { spacing: 14
            Ficha { id: f0; orden: 0; mas: true; icono: "wifi"; otro: "wifi_off"; busca: redes.on && !redes.actual && c.activa; on: redes.on; titulo: redes.actual ? redes.actual.name : "Wi-Fi"; sub: redes.actual ? "Conectado" : on ? "Sin conexión" : "Apagado"; onToca: redes.pon(!redes.on); onLargo: c.verRedes = true }
            Ficha { id: f1; orden: 0; icono: "bluetooth"; gesto: "late"; on: !!c.bt && c.bt.on; titulo: c.btCon ? c.btCon.n : "Bluetooth"
                sub: c.btCon ? "Conectado" + (c.btCon.b >= 0 ? " · " + c.btCon.b + " %" : "") : on ? "Encendido" : c.bt && c.bt.espera ? "Encendiendo…" : "Apagado"
                // con el servicio parado, el sistema puede pedir la contrasena: el panel se aparta para que se vea
                onToca: { const h = c.bt.hay; c.bt.pon(!c.bt.on); if (!h) c.fuera() } onLargo: c.ajustes("bluetooth") } }
        Row { spacing: 14
            Cae { orden: 1; width: 172; height: 160
              Rectangle { anchors.fill: parent; radius: 24; color: Tema.boton
                Rotulo { pasea: true; x: 16; y: 72; width: 140; quieto: !c.vivo; text: c.media ? (c.media.trackTitle || c.media.identity) : "Nada sonando"; color: c.media ? Tema.texto : Tema.tenue; tam: 14 }
                Rotulo { x: 16; y: 92; width: 140; quieto: !c.vivo; text: c.media ? c.media.trackArtist || "" : ""; color: Tema.tenue; tam: 12 }
                Caratula { x: 16; y: 16; width: 46; height: 46; url: c.visible && c.media ? c.media.trackArtUrl : "" }
                Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 } spacing: 22
                    Mando { tam: 30; puede: c.media !== null && c.media.canGoPrevious; icono: "skip_previous"; hacia: -1; onToca: c.media.previous() }
                    Mando { tam: 30; puede: c.media !== null; icono: "play_arrow"; otro: "pause"; cambia: c.media !== null && c.media.isPlaying; onToca: c.media.togglePlaying() }
                    Mando { tam: 30; puede: c.media !== null && c.media.canGoNext; icono: "skip_next"; hacia: 1; onToca: c.media.next() } } } }
            Cae { orden: 1; width: 79; height: 160; Barra { anchors.fill: parent; tipo: "bri"; tinte: "#ff9f0a"; valor: c.bri; onMueve: x => c.ponBri(x) } }
            Cae { orden: 1; width: 79; height: 160; Barra { anchors.fill: parent; mudo: c.mudo; tinte: c.mudo ? Tema.rojo : Tema.azul; valor: c.vol; onMueve: x => c.ponVol(x) } } }
        Grid { id: malla; columns: 4; columnSpacing: 10; rowSpacing: 12
            Redondo { orden: 2; icono: "flight"; gesto: "vuela"; nombre: "Avión"; on: c.avion && !redes.on; onToca: { const a = redes.on; c.avion = a; c.azulAvion(a); if (redes.ensayo) redes.pon(!a); else c.corre("nmcli radio all " + (a ? "off" : "on")) } }
            Redondo { orden: 2; icono: "notifications"; otro: "notifications_off"; tachado: c.dnd; gesto: "campana"; nombre: "Silencio"; on: c.dnd; tinte: Tema.rojo; onToca: c.silencia() }
            Redondo { orden: 2; icono: "screenshot_region"; gesto: "encuadra"; nombre: "Captura"; onToca: c.recorta() }
            Redondo { orden: 2; icono: "nightlight"; gesto: "mece"; nombre: "Luz nocturna"; on: c.noche; tinte: "#ff9f0a"; onToca: { c.noche = !c.noche; c.corre("$HOME/.local/bin/hyper-ajustes --lectura " + (c.noche ? "si" : "no")) } }
            Redondo { orden: 3; icono: "mic"; otro: "mic_off"; tachado: !c.micro; nombre: "Micrófono"; on: !c.micro; tinte: Tema.rojo; onToca: { c.micro = !c.micro; c.corre("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ " + (c.micro ? 0 : 1)) } }
            Redondo { orden: 3; icono: "coffee"; gesto: "mece"; nombre: "Sin apagar"; on: c.despierto; tinte: "#f59a00"; onToca: { c.despierto = !c.despierto; c.corre("xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/presentation-mode -n -t bool -s " + c.despierto) } }
            Redondo { id: r5; orden: 3; icono: "settings"; gesto: "gira"; nombre: "Ajustes"; onToca: { const p = r5.mapToItem(c, 41, 31); c.app("hyper-ajustes", p.x, p.y) } }
            Redondo { orden: 3; icono: "content_paste"; gesto: "salta"; nombre: "Portapapeles"; onToca: c.copiado() }
            Redondo { orden: 4; icono: c.graba ? "stop_circle" : "videocam"; muda: true; gesto: ""; nombre: c.graba ? "Detener" : "Grabar"; on: c.graba; tinte: Tema.rojo; onToca: { if (c.luego !== "") return; c.graba = !c.graba; c.trasGesto("$HOME/.local/bin/hyper-graba") } }
            Redondo { id: r7; orden: 4; icono: "monitoring"; gesto: "sube"; nombre: "Tareas"; onToca: { const p = r7.mapToItem(c, 41, 31); c.app("xfce4-taskmanager", p.x, p.y) } }
            Redondo { orden: 4; icono: "lock"; gesto: "cierra"; nombre: "Bloquear"; onToca: c.trasGesto("xflock4") }
            Redondo { orden: 4; icono: "power_settings_new"; nombre: "Apagar"; onToca: c.energia() } }
    }
    Redes { id: redes; abierta: c.verRedes; vivo: c.vivo; velo: f0.k; ficha: f0; wifi: c.wifi; x0: col.x; y0: col.y + 36; onVuelve: c.sinRedes(); onAjustes: c.ajustes("wifi") }
    signal energia()
    signal recorta(); signal copiado(); signal app(string id, real x, real y); signal ajustes(string seccion)
}
