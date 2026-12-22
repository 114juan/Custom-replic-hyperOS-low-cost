import QtQuick
import Hyper
import ".."
Pagina { id: p; titulo: "Acerca de este PC"; readonly property var e: Sistema.equipo(); property var u: Sistema.uso()
    Timer { interval: 10000; repeat: true; running: Sis.visible; onTriggered: p.u = Sistema.uso() }
    component Barra: Fila { id: f; property real parte: 0; property color tono: Tema.desliza; mas: 18; Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 15 } height: 10; radius: 5; color: Tema.carril; Rectangle { height: 10; radius: 5; width: Math.max(10, parent.width * f.parte); color: f.parte > .9 ? Tema.rojo : f.tono } } }
    Tarjeta { suelta: true; Item { width: parent.width; height: 116; Row { x: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 18; Cuadro { lado: 60; glifo: "laptop_windows"; color: "#3482ff" } Column { anchors.verticalCenter: parent.verticalCenter; spacing: 3; Text { text: p.e.sistema || "Linux"; color: Tema.texto; font { family: Tema.letra; pixelSize: 23; weight: Font.Medium } } Text { width: p.ancho - 118; text: p.e.modelo || ""; color: Tema.tenue; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 14 } } } } } }
    Tarjeta { Barra { titulo: "Almacenamiento"; clave: "disco"; sub: p.u.discoUsado + " usados de " + p.u.disco; valor: p.u.discoLibre + " libres"; parte: p.u.discoParte; tono: "#ffb90e" } Barra { titulo: "Memoria"; clave: "memoria"; sub: p.u.memoriaUsada + " en uso"; valor: p.u.memoria; parte: p.u.memoriaParte } }
    Tarjeta { grupo: "Equipo"; Fila { titulo: "Nombre"; clave: "nombre"; valor: p.e.nombre || "" } Fila { titulo: "Procesador"; clave: "procesador"; sub: p.e.nucleos + (p.e.nucleos === 1 ? " núcleo" : " núcleos"); valor: p.e.procesador || "" } Fila { titulo: "Gráfica"; clave: "grafica"; valor: p.e.grafica || "Desconocida" } }
    Tarjeta { grupo: "Sistema"; Fila { titulo: "Sistema"; clave: "sistema"; valor: p.e.sistema || "" } Fila { titulo: "Escritorio"; valor: p.e.escritorio || "" } Fila { titulo: "Núcleo"; valor: "Linux " + (p.e.nucleo || "") } Fila { titulo: "Tiempo encendido"; clave: "encendido"; valor: p.u.encendido || "" } }
}
