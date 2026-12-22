// Campo de texto en pastilla (buscador) o en tarjeta (dialogos)
import QtQuick
import "."
Rectangle { id: c
    property alias text: t.text; property string pista; property string icono; property bool oculto: false; property bool ver: false; property alias entrada: t; property alias numeros: t.inputMethodHints; signal acepta(); signal cambia(string s)
    height: 38; radius: icono === "search" ? 19 : 13; color: icono === "search" ? Tema.tarjeta : Tema.campo; border { width: t.activeFocus && icono !== "search" ? 2 : 0; color: Tema.desliza }
    function enfoca() { t.forceActiveFocus(); t.selectAll() }
    Simbolo { id: ic; visible: c.icono !== ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: c.icono; tam: 20; color: "#77777a" }
    Text { anchors { left: t.left; leftMargin: 2; right: t.right; verticalCenter: parent.verticalCenter } visible: t.text === ""; text: c.pista; color: "#707072"; elide: Text.ElideRight; font: t.font }
    TextInput { id: t; anchors { left: parent.left; leftMargin: c.icono ? 38 : 14; right: b.left; rightMargin: 4; verticalCenter: parent.verticalCenter } color: Tema.texto; clip: true; selectByMouse: true; selectionColor: Tema.azul; activeFocusOnTab: true; echoMode: c.oculto && !c.ver ? TextInput.Password : TextInput.Normal; passwordCharacter: "•"; font { family: Tema.letra; pixelSize: 15 } cursorDelegate: Rectangle { width: 1.5; color: Tema.desliza; visible: parent.activeFocus }
        onTextEdited: c.cambia(text); onAccepted: c.acepta() }
    MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.IBeamCursor; onPressed: t.forceActiveFocus() }
    Boton { id: b; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } width: visible ? 30 : 0; height: 30; tam: 18; visible: c.oculto || (c.icono === "search" && t.text !== ""); icono: c.oculto ? (c.ver ? "visibility_off" : "visibility") : "close"; onToca: { if (c.oculto) c.ver = !c.ver; else { t.text = ""; c.cambia("") } t.forceActiveFocus() } }
}
