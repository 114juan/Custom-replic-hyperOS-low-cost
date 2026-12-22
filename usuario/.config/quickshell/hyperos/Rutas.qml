// Imagen que prueba una lista de archivos hasta dar con uno que exista. No usa el cargador de iconos de Quickshell, que llega a cerrarse
import QtQuick
Image {
    property var rutas: []; property int van: 0; readonly property bool hay: status === Image.Ready
    onRutasChanged: van = 0
    asynchronous: true; mipmap: true; source: van < rutas.length ? rutas[van] : ""
    onStatusChanged: if (status === Image.Error && van < rutas.length) van++
}
