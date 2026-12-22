#pragma once
#include <QString>
#include <QVector>
#include <atomic>
#include <functional>
#include <memory>
enum Tipo { Carpeta, Imagen, Video, Audio, Comprimido, Pdf, Doc, Hoja, Presenta, Texto, Codigo, Ejecutable, Fuente, Disco, Otro };
struct Entrada { QString ruta, nombre, extra, info; qint64 tam = 0, fecha = 0; int hijos = -1; quint8 tipo = Otro; bool dir = false, enlace = false, oculto = false; };
using Lista = QVector<Entrada>;
Tipo tipoDe(const QString &nombre, uint modo);
QString extDe(const QString &nombre);
Lista leeCarpeta(const QString &ruta, QString *error);
Lista indexa(const QString &raiz, std::atomic<bool> *para);          // archivos del usuario (nada de programas ni ocultos)
void buscaEn(const QString &raiz, const QString &texto, bool ocultos, std::atomic<bool> *para, const std::function<void(const Lista &)> &lote);
int cuenta(const QString &ruta, bool ocultos);
QString llano(const QString &s);                                      // sin tildes ni mayusculas
QString tamTexto(qint64 b);
QString nombreTipo(const Entrada &e);
