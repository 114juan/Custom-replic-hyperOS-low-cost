// Caratula recortada a cualquier forma (la de la pastilla es apaisada y crece hasta el cuadro de la tarjeta sin deformarse)
import QtQuick
Item {
    id: k; property string url: ""; property real radio: 4; property int nitidez: 160
    Rectangle { anchors.fill: parent; visible: !k.hay; radius: k.radio; antialiasing: true; color: "#4a4a50"; Simbolo { anchors.centerIn: parent; text: "music_note"; tam: Math.max(9, Math.round(k.height * .62)); color: "#d8d8dc" } }
    Image { id: im; visible: false; asynchronous: true; retainWhileLoading: true; mipmap: true; sourceSize: Qt.size(k.nitidez, k.nitidez); fillMode: Image.PreserveAspectFit; source: k.url }
    readonly property bool hay: im.status === Image.Ready || im.status === Image.Loading && im.implicitWidth > 0
    readonly property real fi: Math.max(1, im.implicitWidth) / Math.max(1, im.implicitHeight); readonly property real fk: Math.max(1, width) / Math.max(1, height); readonly property real uw: fi > fk ? fk / fi : 1; readonly property real uh: fi > fk ? 1 : fi / fk
    Foto { anchors.fill: parent; visible: k.hay; src: im; radio: k.radio; uv: Qt.vector4d((1 - k.uw) / 2, (1 - k.uh) / 2, k.uw, k.uh) }
}
