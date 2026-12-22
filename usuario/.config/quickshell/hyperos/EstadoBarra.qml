// Lo que cuenta la barra de estado. Uno solo para la barra y para su copia dentro de las capas, asi nunca dicen cosas distintas
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import QtQuick
Item {
    id: e
    readonly property bool ensayo: Quickshell.env("HYPER_ENSAYO") === "1"
    property bool llena: false; property bool hayVentana: false; property var sinLeer: ({})
    // ---- color: el de lo que queda justo debajo, como en la tablet; sin ventana debajo es transparente y se ve el fondo de pantalla
    property string tono: ""; readonly property color piel: tono === "" ? "transparent" : "#" + tono
    readonly property bool clara: tono !== "" && .299 * piel.r + .587 * piel.g + .114 * piel.b > .6
    readonly property color tinta: clara ? "#1c1c1e" : "#f0eef2"; readonly property color flojo: clara ? "#8c8c92" : "#8b8a90"
    // ---- hora y fecha
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    readonly property string hora: Tema.hora(reloj.date); readonly property string fecha: Qt.locale("es_CO").toString(reloj.date, "ddd, d MMM").replace(/\./g, "")
    // ---- lo que suena: la pastilla sale al empezar a sonar y aguanta un rato en pausa
    property var ultima: null; readonly property var tocan: Mpris.players.values.find(p => p.isPlaying) || null; onTocanChanged: if (tocan) { ultima = tocan; guarda.stop() } else guarda.restart()
    readonly property var media: tocan || (ultima && Mpris.players.values.indexOf(ultima) >= 0 ? ultima : null); readonly property bool suena: tocan !== null
    Timer { id: guarda; interval: 90000; onTriggered: if (e.tarjeta) restart(); else e.ultima = null }
    property bool tarjeta: false   // la tarjeta esta abierta: en la barra se lee la fecha
    property bool vuela: false     // la pastilla anda fuera de la barra (abriendose, abierta o volviendo): su hueco se queda vacio
    readonly property bool pastilla: media !== null && !tarjeta
    // color de la caratula para las ondas y el brillo de la tarjeta; sin color claro, el morado de la tablet
    ColorQuantizer { id: cq; source: e.media && /^(file|https?):/.test(e.media.trackArtUrl) ? e.media.trackArtUrl : ""; depth: 3; rescaleSize: 48 }
    readonly property var viveza: { let a = null, b = null, m = 0, s = 0; for (const c of cq.colors) { const v = c.hsvSaturation * Math.min(1, c.hsvValue * 1.4); if (v > m) { b = a; s = m; a = c; m = v } else if (v > s) { b = c; s = v } } return m > .28 ? [a, s > .28 ? b : a] : [] }
    function tinte(c, s, l) { return c && c.hslHue >= 0 ? Qt.hsla(c.hslHue, Math.min(s, c.hslSaturation), l, 1) : null }
    readonly property color brillo: tinte(viveza[0], .5, .47) || "#4a4ab4"; readonly property color brillo2: tinte(viveza[1], .3, .55) || "#8a78a4"; readonly property color onda: tinte(viveza[0], .3, clara ? .42 : .64) || (clara ? "#6a5a86" : "#9484b0")
    // ---- ondas: 15 pasos por segundo bastan para 13 px y gastan la cuarta parte que ir a 60
    property real fase: 0; Timer { running: e.suena && !e.llena && !e.tarjeta; interval: 66; repeat: true; onTriggered: e.fase += .066 }
    // ---- red, trafico, Bluetooth y no molestar
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null; readonly property var red: ensayo ? { signalStrength: .8 } : wifi && Networking.wifiEnabled ? wifi.networks.values.find(x => x.connected) || null : null
    readonly property bool cable: !red && Networking.devices.values.some(d => d.type !== DeviceType.Wifi && d.connected); readonly property bool conRadio: ensayo || Networking.wifiEnabled
    readonly property int barras: !red ? 0 : red.signalStrength > .6 ? 3 : red.signalStrength > .3 ? 2 : 1
    property bool baja: false; property bool sube: false; property real rx: -1; property real tx: -1
    FileView { id: trafico; path: "/proc/net/dev"; printErrors: false; onLoaded: { let r = 0, t = 0; for (const l of text().split("\n")) { const m = /^\s*(wl\S+|en\S+|eth\S+):\s*(\d+)(?:\s+\d+){7}\s+(\d+)/.exec(l); if (m) { r += +m[2]; t += +m[3] } } if (e.rx >= 0) { e.baja = r - e.rx > 6000; e.sube = t - e.tx > 6000 } e.rx = r; e.tx = t } }
    Timer { running: e.red !== null && !e.llena; interval: 2000; repeat: true; triggeredOnStart: true; onTriggered: trafico.reload() }
    readonly property var bt: Bluetooth.defaultAdapter; readonly property bool azul: !!bt && bt.enabled; readonly property bool azulCon: azul && Bluetooth.devices.values.some(x => x.connected)
    property bool callado: false; FileView { path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/xfce4/xfconf/xfce-perchannel-xml/xfce4-notifyd.xml"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: e.callado = /name="do-not-disturb"[^>]*value="true"/.test(text()) }
    // ---- bateria
    readonly property var pila: UPower.displayDevice; readonly property bool conPila: finge > 0 || UPower.onBattery && !!pila && pila.isLaptopBattery;   // solo cuando se esta gastando: enchufado no se muestra (lo pidio la persona)
    readonly property real finge: parseFloat(Quickshell.env("HYPER_PILA") || "0") / 100; readonly property real carga: finge ? finge : pila ? pila.percentage : 1; readonly property bool enchufada: !finge && !UPower.onBattery
    // ---- de que archivo sale cada icono
    readonly property string tema: "file://" + Quickshell.env("HOME") + "/.local/share/icons/HyperOS/"
    function dibujos(n) { n = String(n).split("/").pop().replace(/\.(png|svg|xpm)$/, ""); return [tema + "grande/simbolicos-apps/" + n + "-symbolic.svg", tema + "64x64/apps/" + n + ".png"] }
    function deBandeja(s) {
        s = String(s); const m = /^image:\/\/icon\/([^?]*)(?:\?path=(.*))?$/.exec(s); if (!m) return [s]   // la imagen la manda el propio programa
        const n = decodeURIComponent(m[1]), r = [], h = "file:///usr/share/icons/"; if (n.startsWith("/")) return ["file://" + n]
        if (m[2]) for (const x of [".svg", ".png"]) r.push("file://" + decodeURIComponent(m[2]) + "/" + n + x)
        for (const c of ["Papirus-Dark/22x22/panel/", "Papirus-Dark/16x16/panel/"]) r.push(h + c + n + ".svg")
        r.push(tema + "32x32/apps/" + n + ".png"); for (const c of ["scalable/apps/" + n + ".svg", "48x48/apps/" + n + ".png", "32x32/apps/" + n + ".png", "22x22/apps/" + n + ".png"]) r.push(h + "hicolor/" + c)
        r.push(tema + "32x32/apps/application-x-executable.png"); return r
    }
    // ---- programas que viven en la bandeja (los que ya tienen sitio propio aqui no se repiten)
    readonly property var bandeja: SystemTray.items.values.filter(i => i.status !== Status.Passive && !/clipman|nm-applet|blueman|network|firewall/i.test(i.id + " " + i.title))
    // ---- apps con avisos sin leer
    readonly property var avisan: Object.keys(sinLeer).map(i => DesktopEntries.byId(i)).filter(d => d)
}
