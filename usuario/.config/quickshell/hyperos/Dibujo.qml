// Icono de aplicacion leido directamente del tema: carga en segundo plano y evita el cargador de Quickshell, que llega a cerrarse
import Quickshell
import QtQuick
Image {
    property string nombre: ""; property int lado: 64; property int van: 0   // 0: tamano exacto, 1: el de 64, 2: entre los de estado (bateria, red), 3: icono generico
    readonly property string limpio: nombre.split("/").pop().replace(/\.(png|svg|xpm)$/, "").replace(/^battery-level-(\d+)(-charging)?(-symbolic)?$/, (t, n, c) => "battery-" + n.padStart(3, "0") + (c || ""))
    readonly property bool falta: van === 3; readonly property int mide: van === 2 ? (lado > 32 ? 48 : 32) : van ? 64 : lado
    onNombreChanged: van = 0
    asynchronous: true; smooth: true; retainWhileLoading: true
    source: "file://" + Quickshell.env("HOME") + "/.local/share/icons/HyperOS/" + mide + "x" + mide + (van === 2 ? "/status/" : "/apps/") + (falta || !limpio ? "application-x-executable" : limpio) + ".png"
    onStatusChanged: if (status === Image.Error && van < 3) van = van || lado !== 64 ? van + 1 : 2
}
