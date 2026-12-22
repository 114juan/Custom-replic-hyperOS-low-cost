import Quickshell
import QtQuick
Item {
    id: e
    property bool activa: false; property bool vivo: false
    signal fuera()
    anchors.fill: parent; visible: activa
    function abre() { sel = 0; k.forceActiveFocus() }
    MouseArea { anchors.fill: parent; onClicked: e.fuera() }
    property int sel: 0
    readonly property var ops: [["lock", "Bloquear", ["xflock4"]], ["bedtime", "Suspender", ["systemctl", "suspend"]], ["logout", "Cerrar sesión", ["xfce4-session-logout", "--logout"]], ["restart_alt", "Reiniciar", ["xfce4-session-logout", "--reboot"]], ["power_settings_new", "Apagar", ["xfce4-session-logout", "--halt"]]]
    function haz(i) { e.fuera(); Quickshell.execDetached(["sh", "-c", "sleep 0.4; exec " + ops[i][2].join(" ")]) }
    Item { id: k; focus: true; Keys.onPressed: x => { if (x.key === Qt.Key_Escape) e.fuera(); else if (x.key === Qt.Key_Right || x.key === Qt.Key_Tab) e.sel = (e.sel + 1) % 5; else if (x.key === Qt.Key_Left) e.sel = (e.sel + 4) % 5; else if (x.key === Qt.Key_Return || x.key === Qt.Key_Enter) e.haz(e.sel) } }
    Row { anchors.centerIn: parent; spacing: 44
        Repeater { model: e.ops
            Column { id: c; required property var modelData; required property int index; spacing: 12; readonly property real k: ek.val; Resorte { id: ek; meta: e.vivo ? 1 : 0; retraso: 150 + Tema.turno(c.index); entra: .46; sale: .22 } opacity: k; transform: Translate { y: -14 * (1 - c.k) }
                Rectangle { width: 84; height: 84; radius: 42; color: c.index === e.sel ? (c.index === 4 ? Tema.rojo : Tema.azul) : "#2b2b2d"; Behavior on color { ColorAnimation { duration: 200 } } Resorte { id: es; meta: c.index === e.sel ? 1.05 : 1; entra: .3 } scale: es.val; layer { enabled: es.val !== 1; smooth: true } Simbolo { anchors.centerIn: parent; text: c.modelData[0]; tam: 36 }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: e.sel = c.index; onClicked: e.haz(c.index) } }
                Text { width: 84; horizontalAlignment: Text.AlignHCenter; text: c.modelData[1]; color: Tema.texto; font { family: Tema.letra; pixelSize: 14 } } } } }
}
