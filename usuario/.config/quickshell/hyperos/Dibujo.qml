// Icono de aplicacion leido directamente del tema: carga en segundo plano y evita el cargador de Quickshell, que llega a cerrarse
import Quickshell
import QtQuick
Image {
    property string nombre: ""; property int lado: 64; property int van: 0   // 0: tamano exacto, 1: el de 64, 2: icono generico
    readonly property string limpio: nombre.split("/").pop().replace(/\.(png|svg|xpm)$/, "")
    readonly property bool falta: van === 2; readonly property int mide: van ? 64 : lado
    onNombreChanged: van = 0
    asynchronous: true; smooth: true; retainWhileLoading: true
    source: "file://" + Quickshell.env("HOME") + "/.local/share/icons/HyperOS/" + mide + "x" + mide + "/apps/" + (falta || !limpio ? "application-x-executable" : limpio) + ".png"
    onStatusChanged: if (status === Image.Error && van < 2) van = van || lado === 64 ? 2 : 1
}
