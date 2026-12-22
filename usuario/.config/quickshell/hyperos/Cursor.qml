// Cursor de escritura: azul, redondeado, se desliza al escribir y parpadea fundiendose
import QtQuick
Rectangle {
    id: c; width: 2; radius: 1; color: Tema.azul; visible: parent && parent.cursorVisible !== undefined ? parent.activeFocus : true
    Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
    onXChanged: if (visible) late.restart()
    SequentialAnimation { id: late; running: c.visible; loops: Animation.Infinite
        PropertyAction { target: c; property: "opacity"; value: 1 } PauseAnimation { duration: 520 } NumberAnimation { target: c; property: "opacity"; to: 0; duration: 130 } PauseAnimation { duration: 330 } NumberAnimation { target: c; property: "opacity"; to: 1; duration: 130 } }
}
