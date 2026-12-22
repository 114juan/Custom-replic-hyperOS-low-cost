import QtQuick
import Hyper
import ".."
Pagina { titulo: "Idioma y región"; Tarjeta { pie: "El idioma se elige al instalar el sistema; aquí solo se muestra."; Repeater { model: Sistema.idioma(); Fila { required property var modelData; titulo: modelData[0]; valor: modelData[1] } } } }
