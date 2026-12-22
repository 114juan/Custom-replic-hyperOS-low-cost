import QtQuick
import Hyper
import ".."
PaginaLista { id: p; titulo: "Zona horaria"; pista: "Buscar ciudad o región"; elementos: Sistema.zonas(""); onBusca: s => elementos = Sistema.zonas(s)
    fila: Fila { id: f; required property int index; readonly property var d: p.elementos[index] || ({ nombre: "", dif: "", id: "" }); lista: true; titulo: d.nombre; valor: d.dif; lineas: 1; toque: true; onToca: { if (d.id !== Sistema.zona) Sistema.ponZona(d.id); p.vuelve() } derecha: Simbolo { visible: f.d.id === Sistema.zona; text: "check"; tam: 20; color: Tema.desliza } Fondo { fila: f; n: p.elementos.length } }
}
