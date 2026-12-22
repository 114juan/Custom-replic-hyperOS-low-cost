// Lista cuyos elementos se reconocen por su "id": al quitar uno, los demas siguen siendo los mismos y pueden deslizarse a su sitio.
// ScriptModel (Quickshell 0.3.2) solo lo hace bien si primero se quita y luego se actualiza; de una vez, recicla por posicion y borra el ultimo.
import Quickshell
ScriptModel {
    property var lista: []; objectProp: "id"
    onListaChanged: { const n = lista || [], k = new Set(n.map(x => x.id)), f = values.filter(x => k.has(x.id)); if (f.length < values.length) values = f; values = n; if (n.length > 1) values = n.slice() }
}
