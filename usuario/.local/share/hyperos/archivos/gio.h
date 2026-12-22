// Lo que se hace con GIO: abrir con la aplicacion adecuada, discos y una sola copia del programa en marcha
#pragma once
#include <QString>
#include <QStringList>
#include <QVector>
#include <functional>
namespace gio {
struct App { QString id, nombre, icono; bool defecto = false; };
QVector<App> apps(const QString &ruta, bool todas);
QString abre(const QString &ruta);                                  // "" si bien, "sin-app" si nada sabe abrirlo
QString abreCon(const QString &id, const QStringList &rutas, bool siempre);
QString mime(const QString &ruta);
struct Vol { QString id, nombre, ruta; bool montado = false, expulsable = false, usb = false; };
QVector<Vol> volumenes();
void alCambiar(std::function<void()> f);
void monta(const QString &id, std::function<void(QString error, QString ruta)> f);
void expulsa(const QString &id, std::function<void(QString error)> f);
bool yaAbierto(const QStringList &rutas);                           // true si otra copia ya se encarga
void sirve(std::function<void(QStringList)> f);
}
