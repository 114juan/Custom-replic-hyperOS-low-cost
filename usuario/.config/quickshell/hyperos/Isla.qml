// Pildora que nace de la barra de estado para contar algo que acaba de pasar en el equipo (cargador, Bloq Mayus, auriculares, Wi-Fi) y se recoge sola.
// Solo aparece con un cambio real; en reposo no gasta nada
import Quickshell
import QtQuick
PanelWindow {
    id: o
    property string que: ""; property string texto: ""; property bool on: false; property real nivel: 1; property bool activa: false; property bool mucha: false
    function carga(si, n) { const v = activa && que === "carga"; que = "carga"; on = si; nivel = n; texto = (si ? "Cargando" : "Con batería") + "  •  " + Math.round(n * 100) + " %"; if (si) { lleno.va(0, 1); if (v) rayo.haz(); else tarda.restart() } else lleno.salta(1); sal(2600) }
    function mayus(si) { que = "mayus"; on = si; texto = si ? "Mayúsculas activadas" : "Mayúsculas desactivadas"; if (activa) tecla.haz(); else tarda.restart(); sal(si ? 1900 : 1200) }
    // auriculares: los oye el ayudante; Wi-Fi: los arcos se llenan al entrar en una red y la raya se traza al perderla
    function cascos(si) { que = "otro"; disp = null; on = si; dibujo.tachado = false; dibujo.otro = ""; dibujo.icono = si ? "headphones" : "volume_up"; dibujo.gesto = si ? "mece" : "late"; texto = si ? "Auriculares conectados" : "Sonido por los altavoces"; tarda.restart(); sal(2200) }
    // aparato Bluetooth: su dibujo, su nombre y, si la dice, su bateria (llega un poco despues de conectar: la pildora se ensancha sola)
    property var aparatos: []; property var disp: null; readonly property var ahora: disp ? aparatos.find(x => x.r === disp.r) || null : null; readonly property string cola: que === "otro" && on && ahora && ahora.b >= 0 ? "  •  " + ahora.b + " %" : ""
    function azul(si, d) { const n = d.n || "Bluetooth", c = d.i || ""; que = "otro"; on = si; disp = d; dibujo.tachado = false; dibujo.otro = ""
        dibujo.icono = /^audio|headset|headphone/.test(c) ? "headphones" : /mouse/.test(c) ? "mouse" : /keyboard/.test(c) ? "keyboard" : /gaming/.test(c) ? "stadia_controller" : /^phone/.test(c) ? "smartphone" : si ? "bluetooth_connected" : "bluetooth"
        dibujo.gesto = si ? "mece" : "late"; texto = (n.length > 26 ? n.slice(0, 25).trim() + "…" : n) + (si ? "" : "  •  desconectado"); tarda.restart(); sal(si ? 2800 : 2000) }
    function wifi(nombre) { que = "otro"; disp = null; on = nombre !== ""; dibujo.tachado = false; dibujo.otro = "wifi_off"; dibujo.icono = "wifi"; dibujo.gesto = ""; texto = nombre || "Sin conexión Wi‑Fi"; if (nombre) dibujo.busca = true; tarda.restart(); sal(2400) }
    function sal(ms) { fin.interval = ms; activa = true; fin.restart() }
    Timer { id: fin; onTriggered: o.activa = false }
    Timer { id: tarda; interval: 260 * Tema.lento; onTriggered: if (o.que === "carga") rayo.haz(); else if (o.que === "mayus") tecla.haz(); else if (dibujo.icono !== "wifi") dibujo.haz(); else if (o.on) dibujo.busca = false; else dibujo.tachado = true }   // el gesto empieza cuando la pildora ya se ha abierto
    anchors.top: true; margins.top: viva ? 0 : -300
    exclusionMode: ExclusionMode.Ignore; aboveWindows: true; focusable: false; color: "transparent"
    // no se oculta nunca (ver Osd.qml): en reposo queda vacia, fuera y con 1 px de zona
    readonly property bool viva: activa || k.val > .004; implicitWidth: 380; implicitHeight: 56
    mask: Region { x: o.viva ? 20 : 0; width: o.viva ? 340 : 1; height: o.viva ? 56 : 1 }
    Suave { id: k; meta: o.activa ? 1 : 0; dur: .44; durBaja: .3 }
    Suave { id: lleno; dur: 1; val: 1; meta: 1 }
    readonly property real ve: Math.max(0, Math.min(1, (k.val - .78) / .2))   // el texto aparece cuando ya cabe: antes asomaba cortado por los bordes
    Rectangle {
        id: caja; visible: o.viva; anchors.horizontalCenter: parent.horizontalCenter; y: -34 + 42 * k.val; height: 40; radius: 20; color: "#050306"; border { width: 1; color: "#2c2c2f" } clip: k.running
        property real largo: fila.implicitWidth + 38; Suave { id: an; meta: caja.largo; dur: .3; vale: o.activa && k.val > .9 } width: Math.round((58 + (an.val - 58) * k.val) / 2) * 2
        Row { id: fila; anchors.centerIn: parent; spacing: 11; opacity: o.ve
            Item { width: o.que === "carga" ? 42 : 22; height: 22; anchors.verticalCenter: parent.verticalCenter
                Item { visible: o.que === "carga"; anchors.fill: parent
                    Vivo { id: rayo; x: -4; anchors.verticalCenter: parent.verticalCenter; gesto: "late"; icono: o.on ? "bolt" : "battery_android_full"; visible: o.on; tam: 19; color: "#34c759" }
                    Rectangle { id: pila; x: o.on ? 13 : 6; y: 4; width: 27; height: 14; radius: 4.5; color: "transparent"; border { width: 1.5; color: "#8a8a8e" }
                        Rectangle { x: 3; y: 3; height: 8; radius: 2; width: Math.max(2, 21 * o.nivel * lleno.val); color: o.on ? "#34c759" : o.nivel <= .2 ? Tema.rojo : Tema.texto } }
                    Rectangle { x: pila.x + 28; y: 9; width: 2; height: 4; radius: 1; color: "#8a8a8e" } }
                Vivo { id: tecla; visible: o.que === "mayus"; anchors.centerIn: parent; gesto: "sube"; icono: "keyboard_capslock"; tam: 22; color: o.on ? Tema.azul : Tema.tenue; Behavior on color { ColorAnimation { duration: 160 } } }
                Vivo { id: dibujo; visible: o.que === "otro"; anchors.centerIn: parent; tam: 21; color: o.on ? Tema.azul : Tema.tenue } }
            Rotulo { anchors.verticalCenter: parent.verticalCenter; text: o.texto + o.cola; tam: 14; peso: Font.Medium; quieto: k.val < .6; width: implicitWidth } }
        MouseArea { anchors.fill: parent; onClicked: o.activa = false } }
}
