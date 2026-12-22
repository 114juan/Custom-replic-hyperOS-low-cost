pragma Singleton
// Medidas tomadas de las capturas de la tableta (1280x800) y llevadas a 7/8: a 1120x700 la ventana es la misma imagen
import QtQuick
import Hyper
QtObject {
    id: t
    readonly property color fondo: "#000000"; readonly property color tarjeta: "#242424"; readonly property color hondo: "#1b1b1c"; readonly property color linea: "#1b1b1b"; readonly property color flota: "#2c2c2e"; readonly property color campo: "#363638"
    readonly property color texto: "#f2f2f2"; readonly property color tenue: "#8c8c8c"; readonly property color grupo: "#8f98a8"; readonly property color apagado: "#5c5c5e"
    readonly property color azul: "#277af7"; readonly property color desliza: "#4787ff"; readonly property color conectado: "#0073dd"; readonly property color enlace: "#3482ff"; readonly property color rojo: "#fa382e"; readonly property color verde: "#1ccc3c"; readonly property color carril: "#434345"; readonly property color sinAzul: "#4e4e50"
    readonly property string letra: "MiSans Latin"
    readonly property int radio: 15; readonly property int fila: 50; readonly property int hueco: 11; readonly property int dentro: 14
    readonly property FontMetrics m16: FontMetrics { font { family: t.letra; pixelSize: 16 } } readonly property FontMetrics m14: FontMetrics { font { family: t.letra; pixelSize: 14 } }   // implicitWidth se queda viejo en las filas reutilizadas
    property bool teclado: false                 // se enseña el foco solo a quien usa el teclado
    property real lento: 1                       // para mirar las animaciones despacio
    readonly property Ajuste animaciones: Ajuste { canal: "xsettings"; prop: "/Gtk/EnableAnimations"; tipo: "bool"; def: true }
    readonly property bool quieto: animaciones.valor === false
}
