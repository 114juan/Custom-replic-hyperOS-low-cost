// Abre programas a traves de hyper-lanza (un proceso diminuto): hacerlo desde el panel le costaba un cuadro, justo al empezar la animacion.
// Uso: Lanza.ya(["orden", "argumento"]) o Lanza.app(entradaDelMenu). Si el ayudante no estuviera, lo hace el panel como antes.
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
Singleton {
    id: l
    function ya(a, carpeta) {
        if (!mozo.running || a.some(x => /[\x1e\x1f]/.test(x))) { Quickshell.execDetached(a); return }
        mozo.write((carpeta || "") + "\x1f" + a.map(String).join("\x1f") + "\x1e")
    }
    function app(e) { if (e.runInTerminal || !e.command || !e.command.length) e.execute(); else ya(e.command, e.workingDirectory) }
    Process { id: mozo; running: true; stdinEnabled: true; command: [Quickshell.env("HOME") + "/.local/bin/hyper-lanza"]; onExited: vuelve.start() }
    Timer { id: vuelve; interval: 5000; onTriggered: mozo.running = true }
    Component.onDestruction: vuelve.stop()
}
