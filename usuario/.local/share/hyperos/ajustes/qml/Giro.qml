// Circulo de espera de HyperOS: un aro con un punto que da vueltas
import QtQuick
import "."
Item { id: g; property bool andando: true; property int lado: 17; property color tinta: "#8c8c8c"; width: lado; height: lado; visible: andando
    Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 1.6; color: g.tinta } } Item { anchors.fill: parent; Rectangle { x: parent.width * .5 - 1.5; y: 3.2; width: 3; height: 3; radius: 1.5; color: g.tinta } RotationAnimator on rotation { from: 0; to: 360; duration: 1000; loops: Animation.Infinite; running: g.andando && g.visible } } }
