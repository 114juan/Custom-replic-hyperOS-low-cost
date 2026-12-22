// Pruebas del motor. Solo trabaja dentro de la carpeta que recibe (jaula en operaciones.cpp con -DHYPER_PRUEBA).
// Uso: prueba <carpeta vacia en scratchpad> [<carpeta en otro disco, tambien en scratchpad>]
#include "../operaciones.h"
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <cstdio>
#include <sys/xattr.h>
#include <unistd.h>
using namespace ops;
static int bien = 0, mal = 0; static QString R, O;
static void ok(bool c, const char *n) { printf("  %s %s\n", c ? "bien " : "MAL  ", n); if (c) bien++; else mal++; }
static void pon(const QString &r, const QByteArray &d) { QDir().mkpath(QFileInfo(r).path()); QFile f(r); if (f.open(QIODevice::WriteOnly)) f.write(d); }
static QByteArray lee(const QString &r) { QFile f(r); return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray("<<no>>"); }
static bool hay(const QString &r) { QFileInfo i(r); return i.exists() || i.isSymLink(); }
static QString huella(const QString &d) { QStringList l; QDirIterator it(d, QDir::AllEntries | QDir::Hidden | QDir::System | QDir::NoDotAndDotDot, QDirIterator::Subdirectories); while (it.hasNext()) { it.next(); const QFileInfo i = it.fileInfo(); l << QDir(d).relativeFilePath(i.filePath()) + "|" + (i.isSymLink() ? "L" + i.symLinkTarget().section('/', -1) : i.isDir() ? "D" : QCryptographicHash::hash(lee(i.filePath()), QCryptographicHash::Md5).toHex() + QString::number(i.lastModified().toSecsSinceEpoch()) + QString::number(int(i.permissions()))); } l.sort(); return l.join('\n'); }
static int restos(const QString &d) { int n = 0; QDirIterator it(d, {".hyper-*"}, QDir::AllEntries | QDir::Hidden | QDir::System, QDirIterator::Subdirectories); while (it.hasNext()) { it.next(); n++; } return n; }
static void arbol(const QString &d) { pon(d + "/uno.txt", "uno"); pon(d + "/sub/dos.bin", QByteArray(3000000, 'x') + "fin"); pon(d + "/sub/hondo/ñandú 日本.txt", "raro"); pon(d + "/sub/vacio.txt", ""); QDir().mkpath(d + "/carpeta vacia"); QFile::setPermissions(d + "/uno.txt", QFile::Permissions(0x6400)); QFile::link("uno.txt", d + "/enlace"); QFile::link("/no/existe", d + "/roto"); }
static std::function<Resp(const Conflicto &, bool *)> di(Resp r, int *n = nullptr, bool todos = false) { return [=](const Conflicto &, bool *t) { if (n) ++*n; *t = todos; return r; }; }

static void comunes(const QString &A, const QString &B, const char *nom, bool otroDisco) {
    printf("[%s]\n", nom); QDir().mkpath(A); QDir().mkpath(B);
    arbol(A + "/arbol"); const QString h = huella(A + "/arbol");
    { Trabajo t; t.copia({A + "/arbol"}, B); ok(t.errores.isEmpty() && huella(B + "/arbol") == h && huella(A + "/arbol") == h, "copia de carpeta identica (contenido, fechas, permisos, enlaces)"); ok(t.hechos.size() == 1 && t.hecho == t.total, "progreso llega al total"); }
    { pon(A + "/c.txt", "nuevo"); pon(B + "/c.txt", "viejo"); int n = 0; Trabajo t; t.pregunta = di(Omitir, &n); t.copia({A + "/c.txt"}, B); ok(n == 1 && lee(B + "/c.txt") == "viejo" && t.omitidos == 1, "conflicto: pregunta y omitir respeta el destino"); }
    { Trabajo t; t.copia({A + "/c.txt"}, B); ok(lee(B + "/c.txt") == "viejo", "sin nadie que responda nunca sobrescribe"); }
    { Trabajo t; t.pregunta = di(Ambos); t.copia({A + "/c.txt"}, B); ok(lee(B + "/c.txt") == "viejo" && lee(B + "/c (2).txt") == "nuevo", "conservar ambos"); }
    { Trabajo t; t.pregunta = di(Reemplazar); t.copia({A + "/c.txt"}, B); ok(lee(B + "/c.txt") == "nuevo" && lee(A + "/c.txt") == "nuevo", "reemplazar"); }
    { Trabajo t; t.pregunta = di(Cancelar); pon(B + "/c.txt", "viejo"); t.mueve({A + "/c.txt"}, B); ok(t.cancelar && lee(A + "/c.txt") == "nuevo" && lee(B + "/c.txt") == "viejo", "cancelar en el conflicto no cambia nada"); }
    { Trabajo t; t.pregunta = di(Reemplazar); t.mueve({A + "/c.txt"}, B); ok(!hay(A + "/c.txt") && lee(B + "/c.txt") == "nuevo", "mover reemplazando"); }
    { pon(A + "/x", "archivo"); pon(B + "/x/dentro", "1"); Trabajo t; t.pregunta = di(Reemplazar); t.mueve({A + "/x"}, B); ok(lee(A + "/x") == "archivo" && lee(B + "/x/dentro") == "1", "un archivo nunca reemplaza a una carpeta"); }
    { pon(A + "/m/a", "A2"); pon(A + "/m/b", "B2"); pon(B + "/m/a", "A1"); pon(B + "/m/z", "Z1"); int n = 0; Trabajo t; t.pregunta = [&](const Conflicto &c, bool *) { n++; return c.origenDir ? Reemplazar : Omitir; }; t.mueve({A + "/m"}, B); ok(n == 2 && lee(B + "/m/a") == "A1" && lee(B + "/m/b") == "B2" && lee(B + "/m/z") == "Z1" && lee(A + "/m/a") == "A2" && !hay(A + "/m/b"), "combinar carpetas: lo omitido se queda en origen"); }
    { arbol(A + "/mv"); const QString g = huella(A + "/mv"); Trabajo t; t.mueve({A + "/mv"}, B); ok(t.errores.isEmpty() && huella(B + "/mv") == g && !hay(A + "/mv"), "mover carpeta entera"); Trabajo u; u.mueveA({{t.hechos.value(0).b, t.hechos.value(0).a, {}}}); ok(huella(A + "/mv") == g && !hay(B + "/mv"), "deshacer el traslado"); }
    if (otroDisco) { pon(A + "/gordo", QByteArray(60000000, 'g')); Trabajo t; t.avance = [&](qint64 k, qint64, const QString &) { if (k > 0) t.cancelar = true; }; t.mueve({A + "/gordo"}, B); ok(t.cancelar && QFileInfo(A + "/gordo").size() == 60000000 && !hay(B + "/gordo"), "cancelar a mitad de mover: original intacto y sin copia a medias"); QFile::remove(A + "/gordo"); }
    ok(restos(A) + restos(B) == 0, "no quedan temporales");
}
int main(int c, char **v) {
    QCoreApplication app(c, v); if (c < 2) return 2; R = QDir(v[1]).absolutePath(); if (c > 2) O = QDir(v[2]).absolutePath();
    if (!R.contains("/scratchpad/") || !QDir(R).isEmpty() || (c > 2 && !O.contains("/scratchpad/"))) { printf("las carpetas deben estar vacias y en scratchpad\n"); return 2; }
    qputenv("HYPER_JAULA", (R + (c > 2 ? ":" + O : QString())).toUtf8()); qputenv("HOME", (R + "/casa").toUtf8()); qputenv("XDG_DATA_HOME", (R + "/casa/.local/share").toUtf8()); QDir().mkpath(R + "/casa");
    if (c > 2) {
        comunes(R + "/a", O + "/b", "entre discos distintos", true); comunes(O + "/a2", R + "/b2", "entre discos, al reves", true); printf("[limites del disco]\n");
        { pon(R + "/lleno/g", QByteArray(150000000, 'q')); Trabajo t; t.mueve({R + "/lleno"}, O); ok(!t.errores.isEmpty() && QFileInfo(R + "/lleno/g").size() == 150000000 && !hay(O + "/lleno"), "sin espacio: avisa antes y no toca nada"); }
        { pon(R + "/medio/a", QByteArray(1000, 'a')); pon(R + "/medio/b", QByteArray(1000, 'b')); Trabajo t; bool h = false; t.avance = [&](qint64, qint64, const QString &) { if (!h) { h = true; pon(R + "/medio/b", QByteArray(150000000, 'b')); } }; t.mueve({R + "/medio"}, O); printf("      (%s)\n", qPrintable(t.errores.join("; ")));
          ok(!t.errores.isEmpty() && QFileInfo(R + "/medio/b").size() == 150000000 && !hay(O + "/medio/b"), "disco lleno a mitad de mover: el que no cupo conserva el original"); ok(lee(O + "/medio/a").size() == 1000, "lo que si cupo esta completo en el destino"); ok(restos(O) == 0, "sin temporales tras el fallo"); }
        { pon(O + "/p/uno.txt", "usb"); Trabajo t; t.papelera({O + "/p/uno.txt"}); ok(t.errores.isEmpty() && !hay(O + "/p/uno.txt") && t.hechos.value(0).b.startsWith(O + "/.Trash-"), "papelera propia del otro disco"); const auto l = listaPapelera({O}); ok(l.size() == 1 && l[0].original == O + "/p/uno.txt", "se lista con su ruta original"); Trabajo r; r.restaura({{l.value(0).archivo, l.value(0).original, l.value(0).info}}); ok(lee(O + "/p/uno.txt") == "usb" && listaPapelera({O}).isEmpty(), "se restaura"); }
        printf("RESULTADO %d bien, %d mal\n", bien, mal); return mal ? 1 : 0;
    }
    comunes(R + "/a", R + "/b", "mismo disco", false);
    printf("[papelera y borrado]\n");
    { arbol(R + "/p/arbol"); const QString h = huella(R + "/p/arbol"); Trabajo t; t.papelera({R + "/p/arbol"}); ok(t.errores.isEmpty() && !hay(R + "/p/arbol"), "a la papelera"); arbol(R + "/p/arbol"); Trabajo t2; t2.papelera({R + "/p/arbol"}); const Par p1 = t.hechos.value(0), p2 = t2.hechos.value(0); ok(!p2.b.isEmpty() && p2.b != p1.b, "dos con el mismo nombre no se pisan"); Trabajo r; r.restaura({{p1.b, p1.a, p1.info}}); ok(huella(R + "/p/arbol") == h && !hay(p1.info), "restaurar deja todo igual"); Trabajo r2; r2.pregunta = di(Ambos); r2.restaura({{p2.b, p2.a, p2.info}}); ok(hay(R + "/p/arbol (2)/uno.txt") && huella(R + "/p/arbol") == h, "restaurar sobre algo existente pregunta"); ok(listaPapelera({}).isEmpty(), "papelera vacia al final"); }
    { pon(R + "/q/100% raro ñ\n.txt", "z"); Trabajo t; t.papelera({R + "/q/100% raro ñ\n.txt"}); const auto l = listaPapelera({}); ok(l.size() == 1 && l[0].original == R + "/q/100% raro ñ\n.txt", "nombres raros en la papelera"); Trabajo b; b.papelera({l.value(0).archivo}); ok(!b.errores.isEmpty(), "lo de la papelera no se vuelve a tirar"); }
    { pon(R + "/fuera/valioso.txt", "oro"); QDir().mkpath(R + "/bo/d"); QFile::link(R + "/fuera", R + "/bo/d/enlace"); QFile::link(R + "/fuera/valioso.txt", R + "/bo/enlace2"); Trabajo t; t.borra({R + "/bo"}); ok(t.errores.isEmpty() && !hay(R + "/bo") && lee(R + "/fuera/valioso.txt") == "oro", "borrar no sigue enlaces simbolicos");
      QFile::link(R + "/fuera", R + "/bo2"); Trabajo u; u.borra({R + "/bo2/"}); ok(!hay(R + "/bo2") && lee(R + "/fuera/valioso.txt") == "oro", "borrar un enlace a carpeta (con / final) solo quita el enlace"); QFile::link(R + "/fuera", R + "/bo3"); Trabajo w; w.papelera({R + "/bo3"}); ok(lee(R + "/fuera/valioso.txt") == "oro" && !hay(R + "/bo3"), "un enlace a la papelera no arrastra su destino"); }
    { // proteccion de carpetas del sistema: solo se consulta, no se llama a ninguna operacion con rutas reales
      bool todas = true; for (const QString &x : {QString("/"), QString(), QString("relativa"), QString("/usr"), QString("/home"), QString("/home/"), R + "/casa", R + "/casa/", R, QFileInfo(R).path()}) if (!protegida(x)) { printf("      sin proteger: %s\n", qPrintable(x)); todas = false; }
      ok(todas && !protegida(R + "/a/c.txt") && !protegida(R + "/casa/doc.txt"), "carpeta personal, sus superiores y las del sistema: protegidas"); }
    { pon(R + "/ro/dentro/f", "1"); QFile::setPermissions(R + "/ro/dentro", QFile::Permissions(0x5500)); Trabajo t; t.borra({R + "/ro"}); if (getuid()) ok(!t.errores.isEmpty() && lee(R + "/ro/dentro/f") == "1", "sin permiso: informa y no borra"); QFile::setPermissions(R + "/ro/dentro", QFile::Permissions(0x7700)); }
    { pon(R + "/np/a", "1"); pon(R + "/np/b", "2"); QFile::setPermissions(R + "/np/a", QFile::Permissions()); Trabajo t; t.copia({R + "/np"}, R + "/b"); if (getuid()) ok(t.errores.size() == 1 && lee(R + "/b/np/b") == "2", "un archivo ilegible se informa y el resto se copia"); }
    printf("[casos raros]\n");
    { arbol(R + "/s"); Trabajo t; t.copia({R + "/s"}, R + "/s/sub"); t.mueve({R + "/s"}, R + "/s/sub"); ok(t.errores.size() == 2 && !hay(R + "/s/sub/s"), "carpeta dentro de si misma"); QFile::link(R + "/s/sub", R + "/atajo"); Trabajo u; u.copia({R + "/s"}, R + "/atajo"); ok(u.errores.size() == 1 && !hay(R + "/s/sub/s"), "tambien a traves de un enlace"); }
    { pon(R + "/d/f.tar.gz", "1"); Trabajo t; t.copia({R + "/d/f.tar.gz"}, R + "/d"); t.copia({R + "/d/f.tar.gz"}, R + "/d"); ok(hay(R + "/d/f (2).tar.gz") && hay(R + "/d/f (3).tar.gz"), "duplicar en la misma carpeta"); Trabajo m; m.mueve({R + "/d/f.tar.gz"}, R + "/d"); ok(m.errores.isEmpty() && lee(R + "/d/f.tar.gz") == "1", "mover al mismo sitio no hace nada"); }
    { pon(R + "/hl/a", "1"); QDir().mkpath(R + "/hl2"); (void)!link(qPrintable(R + "/hl/a"), qPrintable(R + "/hl2/a")); Trabajo t; t.pregunta = di(Reemplazar); t.mueve({R + "/hl/a"}, R + "/hl2"); ok(lee(R + "/hl2/a") == "1" && lee(R + "/hl/a") == "1", "dos nombres del mismo archivo: no se pierde"); }
    { pon(R + "/xa/f", "1"); setxattr(qPrintable(R + "/xa/f"), "user.nota", "hola", 4, 0); Trabajo t; t.copia({R + "/xa/f"}, R + "/b"); char z[9] = {0}; getxattr(qPrintable(R + "/b/f"), "user.nota", z, 8); ok(QByteArray(z) == "hola", "conserva atributos extendidos"); }
    { for (int i = 0; i < 5; i++) { pon(R + QString("/t/o%1").arg(i), "n"); pon(R + QString("/t2/o%1").arg(i), "v"); } int n = 0; Trabajo t; t.pregunta = di(Ambos, &n, true); QStringList l; for (int i = 0; i < 5; i++) l << R + QString("/t/o%1").arg(i); t.copia(l, R + "/t2"); ok(n == 1 && lee(R + "/t2/o4") == "v" && lee(R + "/t2/o4 (2)") == "n", "aplicar a todos pregunta una vez"); }
    { QString f; pon(R + "/r/a", "1"); pon(R + "/r/b", "2"); ok(!renombra(R + "/r/a", "b", &f).isEmpty() && lee(R + "/r/b") == "2" && lee(R + "/r/a") == "1", "renombrar nunca pisa"); ok(renombra(R + "/r/a", "c", &f).isEmpty() && lee(R + "/r/c") == "1", "renombrar"); ok(!renombra(R + "/r/c", "x/y", &f).isEmpty() && !renombra(R + "/r/c", "..", &f).isEmpty() && !renombra(R + "/casa", "z", &f).isEmpty(), "nombres no validos"); ok(creaCarpeta(R + "/r", "Nueva carpeta", &f).isEmpty() && creaCarpeta(R + "/r", "Nueva carpeta", &f).isEmpty() && f.endsWith("Nueva carpeta (2)"), "crear carpeta"); }
    printf("[comprimidos]\n");
    for (const char *x : {"p.zip", "p.tar.gz", "p.tar.zst"}) { const QString D = R + "/z" + x; arbol(D + "/arbol"); pon(D + "/-raro", "g"); pon(D + "/@otro", "o"); Trabajo t; t.comprime({D + "/arbol", D + "/-raro", D + "/@otro"}, D, x); Trabajo e; e.extrae(D + "/" + x, D); if (!t.errores.isEmpty() || !e.errores.isEmpty()) printf("      %s | %s\n", qPrintable(t.errores.join(';')), qPrintable(e.errores.join(';')));
        ok(lee(D + "/p/arbol/sub/dos.bin") == lee(D + "/arbol/sub/dos.bin") && lee(D + "/p/arbol/sub/hondo/ñandú 日本.txt") == "raro" && lee(D + "/p/-raro") == "g" && lee(D + "/p/@otro") == "o" && restos(D) == 0, x); }
    { pon(R + "/zz/malo.zip", "esto no es un zip"); Trabajo e; e.extrae(R + "/zz/malo.zip", R + "/zz"); ok(e.errores.size() == 1 && restos(R + "/zz") == 0, "comprimido estropeado: error y sin restos"); }
    { arbol(R + "/zu/solo"); Trabajo t; t.comprime({R + "/zu/solo"}, R + "/zu", "solo.zip"); Trabajo e; e.extrae(R + "/zu/solo.zip", R + "/zu"); ok(hay(R + "/zu/solo (2)/uno.txt"), "extraer junto a algo con el mismo nombre no lo pisa"); int n = 0; ok(tamano(R + "/zu/solo", nullptr, &n) == 3000010 && n == 9, "tamano recursivo"); }
    ok(restos(R) == 0, "ningun temporal en toda la prueba"); printf("RESULTADO %d bien, %d mal\n", bien, mal); return mal ? 1 : 0;
}
