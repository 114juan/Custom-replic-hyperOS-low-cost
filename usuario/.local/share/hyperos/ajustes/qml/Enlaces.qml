// «¿Buscas otros ajustes?»: [{t, ruta}] o [{t, f}]
import QtQuick
import QtQuick.Window
import "."
Tarjeta { id: e; property var lista: []; grupo: "¿Buscas otros ajustes?"; Repeater { model: e.lista; Fila { required property var modelData; titulo: modelData.t; clave: modelData.clave || ""; enlace: true; toque: true; onToca: modelData.f ? modelData.f() : Window.window.ve(modelData.ruta) } } }
