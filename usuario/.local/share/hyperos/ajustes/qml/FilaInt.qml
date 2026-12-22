import QtQuick
import "."
Fila { id: f; property bool on: false; property bool puede: true; signal cambia(bool v); toque: puede; onToca: cambia(!on); derecha: Interruptor { on: f.on; activo: f.puede } }
