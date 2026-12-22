// Caratula de lo que suena: esquinas suaves de verdad; mantiene la anterior hasta que la nueva esta lista
import QtQuick
Item {
    id: k
    property string url: ""; property real radio: 12
    Rectangle { anchors.fill: parent; radius: k.radio; color: "#2b2b2d"; Simbolo { anchors.centerIn: parent; text: "music_note"; color: Tema.tenue } }
    Image { id: im; visible: false; asynchronous: true; retainWhileLoading: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(k.width * 2, k.height * 2); source: k.url }
    readonly property bool hay: im.status === Image.Ready || im.status === Image.Loading && im.implicitWidth > 0
    Resorte { id: sale; meta: k.hay ? 1 : 0; z: 1; entra: .34; sale: .2 }
    readonly property real iw: Math.max(1, im.implicitWidth); readonly property real ih: Math.max(1, im.implicitHeight); readonly property real lado: Math.min(iw, ih)
    Foto { anchors.fill: parent; visible: sale.val > .005; opacity: sale.val; src: im; radio: k.radio; uv: Qt.vector4d((1 - k.lado / k.iw) / 2, (1 - k.lado / k.ih) / 2, k.lado / k.iw, k.lado / k.ih) }
}
