QT = core gui qml quick
CONFIG += c++20 release link_pkgconfig qtquickcompiler
CONFIG -= debug
PKGCONFIG += gio-2.0 gio-unix-2.0 xcb
TARGET = hyper-archivos
QMAKE_CXXFLAGS_RELEASE = -O2 -march=native -Wno-misleading-indentation
QMAKE_LFLAGS += -Wl,-O1,--as-needed
HEADERS = operaciones.h entrada.h gio.h motor.h vista.h imagenes.h
SOURCES = main.cpp operaciones.cpp entrada.cpp gio.cpp motor.cpp vista.cpp imagenes.cpp
RESOURCES = recursos.qrc
