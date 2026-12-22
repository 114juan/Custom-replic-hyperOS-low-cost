import Quickshell
import QtQuick
Item {
    id: e
    property bool activa: false; property bool vivo: false
    signal fuera()
    anchors.fill: parent; visible: activa
    function abre() { sel = 0; yendo = -1; k.forceActiveFocus() }
    MouseArea { anchors.fill: parent; onClicked: e.fuera() }
    property int sel: 0; property int yendo: -1
    readonly property var ops: [["lock", "Bloquear", ["xflock4"], "cierra"], ["bedtime", "Suspender", ["systemctl", "suspend"], "mece"], ["logout", "Cerrar sesión", ["xfce4-session-logout", "--logout"], "sale"], ["restart_alt", "Reiniciar", ["xfce4-session-logout", "--reboot"], "vuelta"], ["power_settings_new", "Apagar", ["xfce4-session-logout", "--halt"], "late"]]
    // lo elegido se queda solo y su icono lo cuenta; mientras, todo se retira
    function haz(i) { if (yendo >= 0 || !vivo) return; sel = i; yendo = i; iconos.itemAt(i).cuenta(); adios.restart() }
    Timer { id: adios; interval: 200 * Tema.lento; onTriggered: { e.fuera(); Quickshell.execDetached(["sh", "-c", "sleep 0.4; exec " + e.ops[e.yendo][2].join(" ")]) } }
    Suave { id: solo; meta: e.yendo >= 0 ? 1 : 0; dur: .26; vale: e.vivo }
    Item { id: k; focus: true; Keys.onPressed: x => { if (x.key === Qt.Key_Escape) e.fuera(); else if (e.yendo >= 0) return; else if (x.key === Qt.Key_Right || x.key === Qt.Key_Tab) e.sel = (e.sel + 1) % 5; else if (x.key === Qt.Key_Left) e.sel = (e.sel + 4) % 5; else if (x.key === Qt.Key_Return || x.key === Qt.Key_Enter) e.haz(e.sel) } }
    Row { anchors.centerIn: parent; spacing: 44
        Repeater { id: iconos; model: e.ops
            Column { id: c; required property var modelData; required property int index; spacing: 12; readonly property real k: ek.val; Resorte { id: ek; meta: e.vivo ? 1 : 0; retraso: 150 + Tema.turno(c.index); entra: .46; sale: .22 } function cuenta() { ic.haz() } opacity: k * (e.yendo >= 0 && e.yendo !== c.index ? 1 - .8 * solo.val : 1); transform: Translate { y: -14 * (1 - c.k) }
                Rectangle { width: 84; height: 84; radius: 42; color: c.index === e.sel ? (c.index === 4 ? Tema.rojo : Tema.azul) : "#2b2b2d"; Behavior on color { ColorAnimation { duration: 200 } } Resorte { id: es; meta: zo.pressed ? .95 : c.index === e.sel ? 1.05 : 1; entra: .3; sale: .16 } scale: es.val; layer { enabled: es.val !== 1; smooth: true } Vivo { id: ic; anchors.centerIn: parent; icono: c.modelData[0]; gesto: c.modelData[3]; tam: 36 }
                    MouseArea { id: zo; anchors.fill: parent; hoverEnabled: true; onEntered: if (e.yendo < 0) e.sel = c.index; onClicked: e.haz(c.index) } }
                Text { width: 84; horizontalAlignment: Text.AlignHCenter; text: c.modelData[1]; color: Tema.texto; font { family: Tema.letra; pixelSize: 14 } } } } }
}
