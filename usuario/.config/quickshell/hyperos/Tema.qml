pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
Singleton {
    readonly property color azul: "#277af7"; readonly property color fondo: "#1f1f1f"; readonly property color tarjeta: "#242424"
    readonly property color borde: "#373737"; readonly property color claro: "#edebf0"; readonly property color texto: "#f2f2f2"
    readonly property color tenue: "#a8a8ad"; readonly property color rojo: "#fa382e"; readonly property color boton: "#111112"
    // solo para pruebas: HYPER_LENTO=5 reproduce todo a camara lenta
    readonly property real lento: parseFloat(Quickshell.env("HYPER_LENTO") || "1") * calma
    // Ajustes > Escritorio > Velocidad de animacion, como en la tablet
    property real calma: 1; function lee(t) { const m = /^animacion=(\w+)/m.exec(t); calma = m ? ({ relajada: 1.3, rapida: .75 })[m[1]] || 1 : 1; h24 = /^reloj=24/m.test(t) }
    property FileView recuerdos: FileView { path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hyper-ajustes/recuerdos.ini"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: Tema.lee(text()) }
    // turno de cada fila en una cascada: 0, 58, 108, 150, 184, 210, 228, 238 ms
    function turno(i) { const n = Math.max(0, Math.min(7, i)); return 62 * n - 4 * n * n }
    // alto de la barra de estado y formato de la hora (de 12 horas, como en la tablet; Ajustes > Notificaciones y barra)
    readonly property int barra: 30; property bool h24: false; function hora(d) { return h24 ? Qt.formatTime(d, "HH:mm") : (d.getHours() % 12 || 12) + ":" + String(d.getMinutes()).padStart(2, "0") }
    readonly property color velo: "#e01c1c1e"
    readonly property string letra: "MiSans Latin"; readonly property string simbolos: "Material Symbols Rounded"
}
