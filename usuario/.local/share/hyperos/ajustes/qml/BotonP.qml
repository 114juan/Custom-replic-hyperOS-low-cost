// Boton de pastilla para dialogos y acciones
import QtQuick
import "."
Rectangle { id: b
    property string texto; property color fondo: "#3a3a3c"; property color letra: Tema.texto; property bool activo: true; signal toca()
    implicitWidth: Math.max(96, t.width + 40); height: 40; radius: 20; color: fondo; opacity: activo ? 1 : .4; activeFocusOnTab: activo; scale: m.pressed ? .97 : 1; layer.enabled: scale !== 1; layer.smooth: true; Behavior on scale { Curva { dura: 130 } }
    Keys.onPressed: e => { if (activo && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)) { e.accepted = true; b.toca() } }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: "white"; opacity: m.pressed ? .14 : m.containsMouse ? .06 : 0; Behavior on opacity { Curva { dura: 140 } } }
    Rectangle { anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Tema.desliza } visible: b.activeFocus && Tema.teclado }
    Text { id: t; anchors.centerIn: parent; width: Math.min(implicitWidth, b.width - 16); text: b.texto; color: b.letra; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 15; weight: Font.Medium } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; enabled: b.activo; onClicked: b.toca() }
}
