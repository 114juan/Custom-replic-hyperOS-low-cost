import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { titulo: "Ajustes adicionales"; Component.onCompleted: Sistema.releeHora()
    Tarjeta { grupo: "Sistema"; Fila { titulo: "Fecha y hora"; clave: "fecha"; valor: Sistema.zona ? Sistema.zonaLegible(Sistema.zona).split(",")[0] : ""; flecha: true; onToca: Window.window.dentro("adicionales/fecha") } Fila { titulo: "Idioma y región"; clave: "idioma"; flecha: true; onToca: Window.window.dentro("adicionales/idioma") } Fila { titulo: "Accesibilidad"; clave: "accesibilidad"; flecha: true; onToca: Window.window.dentro("adicionales/accesibilidad") } }
    Tarjeta { grupo: "Configuración clásica"; Fila { titulo: "Ratón y panel táctil"; clave: "raton"; sub: "Se abre en la ventana clásica"; flecha: true; onToca: Sis.lanza("xfce4-mouse-settings") } Fila { titulo: "Configuración de XFCE"; clave: "clasica"; sub: "Todas las opciones avanzadas del escritorio"; flecha: true; onToca: Sis.lanza("xfce4-settings-manager") } }
}
