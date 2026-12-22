QT = core gui qml quick
CONFIG += c++20 release link_pkgconfig no_keywords
CONFIG -= debug
!rapido: CONFIG += qtquickcompiler
PKGCONFIG += gio-2.0 gio-unix-2.0 libxfconf-0 libpulse libpulse-mainloop-glib xrandr x11 xext xdamage
TARGET = hyper-ajustes
QMAKE_CXXFLAGS_RELEASE = -O2 -march=native -Wno-misleading-indentation -Wno-deprecated-declarations
QMAKE_LFLAGS += -Wl,-O1,--as-needed
HEADERS = nucleo.h bus.h xf.h red.h bt.h sonido.h pantalla.h teclado.h apps.h imagenes.h sistema.h fundido.h
SOURCES = main.cpp nucleo.cpp bus.cpp xf.cpp red.cpp bt.cpp sonido.cpp pantalla.cpp teclado.cpp apps.cpp imagenes.cpp sistema.cpp fundido.cpp
RESOURCES = recursos.qrc
