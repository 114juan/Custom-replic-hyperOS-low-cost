// Bluetooth, contado por hyper-azul. No se usa el modulo de Quickshell: solo mira si el servicio existe al arrancar,
// y si se enciende mas tarde el panel no se enteraba nunca
import Quickshell
import Quickshell.Io
import QtQuick
Item {
    id: a
    property bool hay: false; property bool real: false; property string adaptador: ""; property var lista: []; property bool leido: false
    property int quiere: -1; readonly property bool on: quiere < 0 ? real : quiere === 1   // al tocarlo se ve ya como quedara; si no se cumple, vuelve
    property bool espera: false; readonly property var con: on ? lista.find(x => x.c) || null : null   // espera: arrancando el servicio
    signal cambia(bool si, var d)
    // el banco de pruebas nunca toca el Bluetooth de verdad: solo el de su propio bus
    readonly property bool ensayo: !!Quickshell.env("HYPER_ENSAYO") && !Quickshell.env("DBUS_SYSTEM_BUS_ADDRESS")
    function lee(l) {
        let e; try { e = JSON.parse(l) } catch (x) { return }
        const antes = lista; hay = e.hay === 1; adaptador = e.a || ""; real = e.on === 1; lista = e.d; if (quiere === (real ? 1 : 0)) quiere = -1
        if (espera && hay) { if (real) { espera = false; paciencia.stop() } else pon(true) }
        if (leido) { for (const x of e.d) { const v = antes.find(y => y.r === x.r); if (x.c && !(v && v.c)) cambia(true, x) } for (const v of antes) { const x = e.d.find(y => y.r === v.r); if (v.c && !(x && x.c)) cambia(false, v) } } leido = true }
    function pon(si) {
        if (ensayo) return
        if (hay) { quiere = si ? 1 : 0; vuelta.restart(); Quickshell.execDetached(["busctl", "--system", "set-property", "org.bluez", adaptador, "org.bluez.Adapter1", "Powered", "b", si ? "true" : "false"]) }
        else if (si) { espera = true; paciencia.restart(); Quickshell.execDetached(["systemctl", "start", "bluetooth"]) } }
    Timer { id: vuelta; interval: 4000; onTriggered: a.quiere = -1 }
    Timer { id: paciencia; interval: 40000; onTriggered: a.espera = false }   // da tiempo a escribir la contrasena si el sistema la pide
    property int fallos: 0
    Process { id: p; running: true; command: [Quickshell.env("HOME") + "/.local/bin/hyper-azul"]; stdout: SplitParser { onRead: l => { a.fallos = 0; a.lee(l) } } onExited: if (++a.fallos < 5) otra.restart() }
    Timer { id: otra; interval: 4000 * a.fallos; onTriggered: p.running = true }
}
