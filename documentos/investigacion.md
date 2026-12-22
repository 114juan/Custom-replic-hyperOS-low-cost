# Investigación: movimiento de HyperOS 4 y rendimiento en Gemini Lake

Estado: TERMINADO. Fecha: 2026-12-22.

Etiquetas: **[CONFIRMADO]** código fuente, documentación oficial o lectura directa · **[PROBABLE]** ingeniería inversa de terceros o fuente única · **[MITO / NO APLICA]** · **[NO ENCONTRADO]**.

---

## Orden de utilidad (empezar por aquí)

El freno de este equipo es la CPU (B5.0), así que primero va lo que le quita trabajo.

1. **Quitar AV1**: Firefox `media.av1.enabled=false`; en Chrome, ajuste AV1 de YouTube. Sin root (B1.1).
2. **QML**: `visible: false` a todo lo cerrado o fuera de pantalla, sin `clip` en delegados, `layer.enabled` solo durante el fundido, animar posición y escala en vez de tamaño (B4).
3. **picom**: la configuración en uso ya es la recomendada; solo queda probar sin `saved-image-blend` al maximizar (B3.1b).
4. **Muelles con velocidad conservada** al interrumpir (A.1-A.3).
5. **uclamp** a panel y picom, sin root (B5.1).
6. **Navegadores**: ahorro de memoria en Chrome; `browser.tabs.unloadOnLowMemory=true` y menos procesos en Firefox (B2).
7. **Con root, sin tocar arranque**: `min_ttl_ms=1000`, y zswap apagado (ganancia pequeña) (B5.3-B5.4).

Lo que pide permiso del dueño está aparte, en C. Nada de C es prioritario.

---

## A. Movimiento y aspecto de HyperOS 4

### A.0 De dónde salen los números

HyperOS 4 (Android 17) reescribió el lanzador en Flutter + Rust, así que las clases Java de antes (`RectFSpringAnim`, `SpringAnimator`…) ya no están ahí. Los valores de OS4 de abajo proceden de módulos que lo han descompilado y lo miden en el aparato; Xiaomi no publica ninguno. Trátalos como **[PROBABLE]** salvo que se diga otra cosa.

- HyperCeiler (rama principal, última confirmación 2026-12-17): https://github.com/ReChronoRain/HyperCeiler
- Launcher Flair, específico de TABLETA, lanzador 4.50 de HyperOS 3.0.301: https://github.com/Joystickplays/HyperOS-Tablet-Launcher-Flair
- Folme 4.0.0-alpha17 extraído: https://github.com/chenpeigen2/folme
- LiquidDock (tabletas OS3/OS4): https://github.com/yu4032/LiquidDock
- HyperBarFollow (barra de estado OS4): https://github.com/Yinqiu100102/HyperBarFollow

Modelo de muelle Folme (igual en todos): `omega = 2*pi / respuesta`, `rigidez = omega^2`, `c = 2*amortiguación*omega`.

### A.1 Tabla de valores (lo que NO está en miuix)

| Movimiento | Amortiguación | Respuesta (s) | Versión | Fuente |
|---|---|---|---|---|
| Inicio → recientes (fondo: desenfoque y escala) | 0,90 | 0,30 | OS4 | DockRecentsMotion |
| Recientes → inicio (fondo) | 0,95 | 0,45 | OS4 | DockRecentsMotion |
| Entrada de iconos y dock al desbloquear | 0,85 | 0,60 | OS3 tableta | Launcher Flair, «stock» |
| Folme, curva por defecto si no se indica otra | 0,95 | 0,35 | Folme 4.0 | AnimConfig.sDefEase |
| Pulsar (bajar) | 0,99 | 0,15 | Folme 4.0 | FolmeTouch |
| Soltar (subir) | 0,99 | 0,30 | Folme 4.0 | FolmeTouch |
| Soltar, solo opacidad | 0,90 | 0,20 | Folme 4.0 | FolmeTouch |
| Cursor encima: entrar / salir / seguir | 0,99 / 0,99 / 0,90 | 0,60 / 0,40 / 0,40 | Folme 4.0 | FolmeHover |
| Aparecer solo con opacidad | (seno entrada-salida 300 ms) | — | Folme 4.0 | FolmeVisible |
| Desaparecer solo con opacidad | 1,00 | 0,15 | Folme 4.0 | FolmeVisible |
| Aparecer / desaparecer con escala | 0,60 / 0,75 | 0,35 / 0,20 | Folme 4.0 | FolmeVisible |
| Aparecer / desaparecer con desplazamiento | 0,75 / 0,75 | 0,35 / 0,25 | Folme 4.0 | FolmeVisible |
| Aparecer / desaparecer con escala y desplazamiento | 0,65 / 0,75 | 0,35 / 0,25 | Folme 4.0 | FolmeVisible |
| Barra de estado que sigue a la app: mostrar / ocultar | 1,00 / 1,00 | 0,60 / 0,30 | OS4 (réplica del nativo) | XiaomiBarFolme |
| Carpeta: abrir / cerrar | 1,10 / 1,01 | 0,30 / 0,24 | OS2/OS3 (valor inicial del módulo, no garantiza ser el de fábrica) | FolderAnimation |

Escala al pulsar (Folme): `max((lado_mayor - 10 dp) / lado_mayor, 0,9)`. Un botón grande encoge muy poco y uno pequeño nunca baja de 0,9.

Otros datos medidos:

- **Fondo de pantalla en OS4** (sobre una base de 1,05): inicio 1,00; recientes **1,06**; abriendo app **1,14** o **1,18**. Es decir, el fondo se ACERCA al entrar en recientes o en una app.
- **Dock e iconos en recientes**: el inicio encoge hasta **0,95** (progreso = (1 − escala)/0,05, con rebote admitido hasta 1,2).
- **Desbloqueo OS4**: 821 ms de principio a fin, medido. Todos los elementos escalan desde un único punto: centro horizontal y 32,57 % de la altura; cuanto más lejos del punto, más atrás empiezan.
- **Desbloqueo en tableta OS3**: todos los iconos salen a la vez (el retardo escalonado de 0-300 ms existe en el código pero no se usa).
- **Abrir/cerrar app**: en la tableta OS3 el muelle se multiplica por `persist.sys.gesture_anim_magic_speed`, de fábrica **1,2** (más alto = más lento). En OS4 hay tres marchas y un factor equivalente. Las gamas «Lite» usan **0,8** en las transiciones del inicio: Xiaomi ACORTA los tiempos en equipos flojos, útil como referencia aquí.
- **Barra de gestos**: mantener pulsado al subir > 260 ms cuenta como «recientes» (umbral del módulo HyperBarFollow, no de Xiaomi).
- **Cristal del dock OS4** (el de carpeta): radio de desenfoque pequeño 36, grande 500; color de respaldo sin desenfoque `#18FFFFFF` en claro y `#18505050` en oscuro. Ese respaldo es justo lo que usa el sistema cuando no puede difuminar.

- **Barra lateral de OS4** (muelles que LiquidDock 2.7.9 declara portados del original; amortiguación / respuesta s): ancho 0,80/0,58 · alto 0,85/0,40 · radio 0,90/0,68 · gota 0,70/0,60 · puente 0,85/0,55 · separación 0,80/0,68. Rama `archive/2.7.9`, `Launcher450Os4SidebarConfirmationRenderer.java`. Es lo más parecido publicado a una pieza de cristal que cambia de forma: buen punto de partida para dock → línea de gestos, aunque NO es ese movimiento.
- **Fondo del dock OS4**: su tamaño se anima con muelle, no con duración fija (`_DockBackgroundViewState._syncSpringToTarget`, según LiquidDock). Al entrar o salir una app reciente, el ancho debe ir con muelle.

### A.2 Qué pasa al interrumpir

- **[PROBABLE, código OS4]** Al cambiar de destino a mitad, la animación **conserva posición y velocidad** y arranca el muelle nuevo desde ahí; una orden repetida con el mismo destino NO reinicia nada; se usa el muelle del destino nuevo (0,9/0,3 al ir, 0,95/0,45 al volver).
- **[CONFIRMADO en Folme 4.0]** Folme guarda la velocidad por propiedad, así que cada propiedad se redirige por separado.
- En QML esto equivale a `SpringAnimation` o a un integrador propio que lea el valor y la velocidad actuales; `NumberAnimation` con curva NO conserva la velocidad y se nota el frenazo.

### A.3 Conversión a QML

`SpringAnimation` de Qt usa otras unidades (`spring`, `damping`, `mass`), así que no copies los números directamente. Lo más fiel es integrar la fórmula cerrada en un `FrameAnimation`:
`x(t) = destino + e^(-z*w*t) * (d*cos(wd*t) + ((v0 + z*w*d)/wd)*sin(wd*t))`, con `w = 2*pi/respuesta`, `wd = w*sqrt(1-z^2)`, `d = x0 - destino`. Parar cuando `|x - destino| < 0,001` y `|v| < 0,01` (los mismos umbrales que HyperCeiler).

### A.4 Referencia de reserva (Android de serie, NO Xiaomi)

El lanzador de Xiaomi desciende del Quickstep de AOSP. Si falta un número, estos son los del Pixel: abrir app 500 ms con curva enfatizada; icono se funde entre 25 y 75 ms; vuelta al icono con tres muelles (rigidez/amortiguación: x 450/0,965; y 400/0,95; tamaño 500/0,99); asentarse en recientes ≤ 350 ms; tocar una tarjeta 336 ms. Transcripción: https://github.com/makepad/makepad/blob/main/apps/wm/src/launcher_motion.rs

### A.5 Aspecto

**[CONFIRMADO por prensa con el sistema en la mano]** (https://www.ifanr.com/1675208, https://gadgets.beebom.com/guides/xiaomi-hyperos-4-features-list)
- El estilo se llama «cristal de luz suave» (柔光玻璃 / Soft Light Glass): bloqueo, centro de control y carpetas translúcidos, con el fondo asomando tras un material suave. El cristal no cubre todo; texto y controles quedan nítidos.
- La luz y la sombra alrededor cambian al arrastrar un icono o tocar un interruptor.
- Notificaciones: al acumularse se **apilan por capas** en vez de listarse sueltas.
- Centro de control: iconos redondos, interruptores transparentes.
- Bloqueo: reloj que se estira y se mueve.
- Carpetas redimensionables tirando de la esquina; widgets apilables.

**[PROBABLE, filtraciones]** iconos 2,5D, iconos de barra de estado más gruesos, línea de gestos más corta: https://www.notebookcheck.net/New-HyperOS-4-leaks-showcase-biggest-visual-redesign-to-date.1347757.0.html

**[CONFIRMADO] El cristal completo no llega a todos los equipos**: exige Snapdragon 8 Elite, Dimensity 9500 o similar; los demás reciben una versión reducida. Imitar la versión sin desenfoque en vivo es fiel a lo que hace Xiaomi en gama baja, no una renuncia.

**Tabletas**: el dock lleva apps fijas, separador y apps recientes; existe un modo «taller» con barra de tareas ancha; hasta 6 ventanas en pantalla dividida (LiquidDock, IFeng).

### A.6 NO ENCONTRADO (no inventar)

- Muelles o duraciones de la **cortina de notificaciones** y del **centro de control** de OS4.
- Muelle exacto de abrir/cerrar app en OS4 (se conoce el multiplicador, no la base).
- Transformación del **dock en línea de gestos**: no hay medidas publicadas.
- Geometría de **recientes en dos filas** de la tableta (separación, radio, escala).
- Radios y colores exactos del centro de control OS4; ningún análisis cuadro a cuadro ni entrevista técnica con cifras.
- Reseña de OS4 hecha sobre una tableta.

---

## B1. Vídeo por hardware (Chrome 159 y Firefox 162, Xorg)

**Qué decodifica esta GPU [CONFIRMADO con `vainfo` en el propio equipo, driver iHD 26.3.5]:** H.264, HEVC 8 y 10 bits, VP8, **VP9 perfil 0 y perfil 2 (10 bits)**, MPEG-2, VC-1, JPEG. **AV1: no.** La tabla de Intel no lista VP9 de 10 bits para esta familia, pero el driver instalado sí lo ofrece. https://github.com/intel/media-driver/blob/master/docs/media_features.md

### B1.1 Evitar AV1 — lo más útil del bloque
- **Qué / por qué [CONFIRMADO]:** sin decodificador de hardware, AV1 lo hace la CPU. En el informe de Mozilla varias personas cuentan que YouTube les entrega AV1 aunque su equipo no lo acelere, y que al quitarlo pasa a VP9 y baja la CPU. https://bugzilla.mozilla.org/show_bug.cgi?id=1716164
- **Firefox:** `about:config` → `media.av1.enabled` = `false` (de fábrica `true`). Revertir: botón de restablecer.
- **Chrome:** no encontré un interruptor equivalente en `media_switches.cc`. Dos vías: (a) cuenta de YouTube → Configuración → Reproducción y rendimiento → AV1 en «Preferir AV1 para SD» (≤ 480p sigue en AV1, por encima va en VP9) [PROBABLE, foro: https://forum.manjaro.org/t/how-to-enable-hardware-accelerated-video-decoder-for-browsers/154239]; (b) extensión enhanced-h264ify marcando SOLO «bloquear AV1» [PROBABLE, no probada; una extensión lee las páginas donde actúa: decide el dueño].
- **Riesgo:** un sitio que solo sirva AV1 no se vería. Raro.
- **Comprobar:** clic derecho en el vídeo → «Estadísticas para nerds» → Codecs debe decir `vp09` o `avc1`, nunca `av01`.
- **¿Forzar H.264? No hace falta:** VP9 también va por hardware. Solo si, con hardware activo, siguen cayendo fotogramas.
- En una pantalla de 1366x768, elegir 720p: 1080p son 2,25 veces más píxeles para acabar reducidos.

### B1.2 Chrome: NO hacen falta opciones
- **[CONFIRMADO en el código de la versión 159.0.8154.112]** `AcceleratedVideoDecodeLinuxGL` y `AcceleratedVideoDecodeLinuxZeroCopyGL` vienen activadas. https://raw.githubusercontent.com/chromium/chromium/159.0.8154.112/media/base/media_switches.cc
- La página oficial aún dice que VA-API en Linux «no está soportado» formalmente: puede fallar sin aviso. https://chromium.googlesource.com/chromium/src/+/HEAD/docs/gpu/vaapi.md
- **Comprobar:** `chrome://gpu` → «Video Decode: Hardware accelerated» y perfiles en «Video Acceleration Information»; con un vídeo en marcha, `chrome://media-internals` → el decodificador NO debe ser `FFmpegVideoDecoder`, `VpxVideoDecoder` ni `Dav1dVideoDecoder`.
- **Solo si sale desactivado**, en `~/.config/chrome-flags.conf`: `--ignore-gpu-blocklist` y `--enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL`. Revertir: borrar las líneas. Riesgo: saltarse la lista de bloqueo puede dar fallos gráficos.
- **[MITO / NO APLICA]** `VaapiVideoDecoder`, `VaapiVideoDecodeLinuxGL`, `--use-gl=desktop|egl` (nombres viejos); `VaapiIgnoreDriverChecks` (para drivers que no son de Intel); ruta Vulkan (`vulkan-intel` ni siquiera está instalado).

### B1.3 Firefox: tampoco hace falta activar nada
- **[CONFIRMADO en el código, rama principal]** `media.hardware-video-decoding.enabled=true`, `widget.dmabuf.enabled=true`, `media.rdd-ffmpeg.enabled=true`; la lista de bloqueo solo cubre Mesa < 21, NVIDIA y AMD antiguas. Intel en X11 va activado. https://raw.githubusercontent.com/mozilla-firefox/firefox/main/modules/libpref/init/StaticPrefList.yaml · https://fedoraproject.org/wiki/Firefox_Hardware_acceleration
- **Comprobar:** `about:support` → Multimedia → tabla de códecs, columna de hardware en H264 y VP9; a fondo, `MOZ_LOG=FFmpegVideo:5 firefox`.
- **Solo si sale apagado:** `media.hardware-video-decoding.force-enabled=true`. Revertir: restablecer.
- **[MITO / NO APLICA]** `media.ffmpeg.vaapi.enabled` (nombre antiguo, ya no está en la lista actual); decodificación por Vulkan (pensada para NVIDIA).
- No comprobado: no abrí los navegadores, así que falta mirar estas páginas en el equipo.

---

## B2. Navegadores: memoria y tirones con 2 núcleos

### B2.1 Descargar pestañas inactivas
- **Chrome [CONFIRMADO, ayuda oficial]:** Configuración → Rendimiento → Ahorro de memoria → «Equilibrado» (recomendado) o «Máximo» (las duerme antes). Aquí: Máximo si se usan muchas pestañas. Riesgo: al volver a una pestaña dormida, recarga; se pueden excluir sitios. Revertir: mismo menú. https://support.google.com/chrome/answer/12929150
- **Firefox [CONFIRMADO en el código]:** `browser.tabs.unloadOnLowMemory` viene **`false` en Linux** (true en Windows y Mac) → ponerlo en `true`. Actúa cuando el sistema anda corto de memoria y solo con pestañas inactivas más de 10 min. Comprobar o forzar a mano: `about:unloads`. Revertir: restablecer.
- **Beneficio esperado:** menos memoria comprimida y menos procesos despiertos. Sin cifra propia: no lo medí.

### B2.2 Menos procesos
- **Firefox:** `dom.ipc.processCount` 8 → **4** y `dom.ipc.processCount.webIsolated` 4 → **2**. Valores de fábrica [CONFIRMADO]; la mejora es [PROBABLE]: menos memoria a cambio de que pestañas del mismo sitio se estorben más. Comprobar: `about:processes`. Revertir: restablecer.
- **Chrome:** `--process-per-site` junta las pestañas de un mismo sitio (existe [CONFIRMADO]; mejora [PROBABLE]). Riesgo: si cae una, caen todas las de ese sitio.
- **`--renderer-process-limit=N`: poco útil.** De fábrica el tope sale de la RAM (≈ 45 con 8 GB) y el aislamiento por sitio impide mezclar sitios, así que casi no ahorra. https://raw.githubusercontent.com/chromium/chromium/159.0.8154.112/content/browser/renderer_host/render_process_host_impl.cc
- No desactivar el aislamiento de sitios para ahorrar memoria: es una defensa de seguridad.

### B2.3 Chrome: precarga de páginas
- Configuración → Rendimiento → Precargar páginas → **desactivar**. La función y el menú están en la ayuda oficial; que en 2 núcleos quite tirones es [PROBABLE]: evita trabajo en segundo plano, pero algunas páginas abrirán algo más tarde. Revertir: mismo menú.

### B2.4 Firefox: esquinas redondeadas propias
- `widget.gtk.rounded-bottom-corners.enabled` = `false` (existe y viene activado [CONFIRMADO]; ahorro de mezcla [PROBABLE] y pequeño). Revertir: restablecer.

### B2.5 [MITO / NO APLICA]
- `gfx.webrender.all`, `layers.acceleration.force-enabled`: WebRender ya va por hardware. Comprobar en `about:support` → Composición = «WebRender», no «WebRender (Software)».
- `layout.frame_rate=60`: ya sigue a la pantalla con `-1`.
- `--enable-zero-copy`, `--num-raster-threads=4`: con 2 núcleos Chrome usa 1 hilo de rasterizado; subirlo compite con la interfaz.
- `--enable-gpu-rasterization`: normalmente ya activo. Añadir solo si `chrome://gpu` NO dice «Rasterization: Hardware accelerated».
- «Ahorro de energía» de Chrome: la ayuda solo lo lista para Windows, Mac y Chromebook, y su función es recortar trabajo, no dar fluidez.

---

## B3. picom 13 y xfwm4

Fuentes: manual, cambios y ejemplo de la versión 13 — https://github.com/yshui/picom/tree/v13

### B3.1 Configuración base recomendada
```
backend = "glx";            # alternativa a probar: "egl"
vsync = true;
use-damage = true;          # repinta solo lo que cambia
unredir-if-possible = true; # ver aviso
```
- **`use-damage = true` [CONFIRMADO]:** apagarlo repinta la pantalla entera cada vez. `max-brightness` < 1 obliga a apagarlo: no usar.
- **`glx` frente a `xrender`:** el manual lo da por muy superior si hay desenfoque; sin él no hallé comparativa en esta GPU [PROBABLE]. Además xrender + vsync tiene un fallo abierto en la 13 que repinta sin parar tras un cambio de pantalla: https://github.com/yshui/picom/issues/1558
- **`unredir-if-possible` [CONFIRMADO]:** quita al compositor de en medio con vídeo o juego a pantalla completa. Riesgo: parpadeo al entrar y salir. Si molesta, `false`.
- **Comprobar:** `picom --diagnostics`. **Revertir:** guardar copia de `picom.conf` antes.

### B3.1b Lo que ya tiene el equipo (`picom.conf` en uso, leído el 2026-12-22)
- **Ya cumple casi todo:** glx, vsync, use-damage, unredir, sin desenfoque, esquinas 0 a pantalla completa, panel (`name = 'quickshell'`) sin sombra ni animación, y xfwm4 con `use_compositing=false`. No hay que rehacerlo.
- **Lo único a revisar:** la animación `size` usa `saved-image-blend` (0,24 s) y escala (0,42 s), justo la variable que el manual señala como capaz de ralentizar. Prueba: quitar solo la línea `saved-image-blend` y comparar al maximizar. A cambio, el contenido saltará de golpe a su tamaño nuevo. Revertir: volver a ponerla.

### B3.2 Reglas de la versión 13 [CONFIRMADO]
- Con `rules = (...)`, las opciones viejas (`opacity-rule`, `inactive-dim`, `corner-radius-rules`…) **se ignoran**, y las ventanas a pantalla completa ya no pierden solas las esquinas. Añadir `{ match = "fullscreen"; corner-radius = 0; }`; si no, hay mezcla inútil justo al ver vídeo.
- Mejor apagar por regla sombra, desenfoque y animación en las ventanas del panel: ya se animan en QML y animarlas dos veces cuesta el doble.

### B3.3 Animaciones de picom
- Abrir y cerrar con `opacity` y `scale`, cortas. Mientras una animación corre, picom repinta en cada fotograma [CONFIRMADO en `src/picom.c`].
- **Evitar `saved-image-blend`** y animar el cambio de geometría: el manual avisa de que es experimental y «puede ralentizar el sistema».
- Una animación nueva interrumpe a la anterior salvo que se use `suppressions`; van con curva y duración, no con muelle.

### B3.4 Desenfoque: no, o casi no
- El manual lo califica de malo para el rendimiento. Si se quiere en un sitio, `dual_kawase` y solo en esa ventana por regla. Mejor: imagen del fondo ya difuminada en QML, que se calcula una vez.

### B3.5 Solo si hay tirones con todo lo anterior bien
- **`no-frame-pacing = true`:** el manual admite que el ritmo de fotogramas «a veces causa tirones o baja los fps». Probar y comparar. Revertir: quitar la línea. https://github.com/yshui/picom/issues/1072

### B3.6 xfwm4
- **Un solo compositor [CONFIRMADO]:** `xfconf-query -c xfwm4 -p /general/use_compositing` debe dar `false`. Cambiar con `-s false`; revertir con `-s true`.
- Con él apagado, los ajustes de sombras y vblank de xfwm4 no hacen nada.

### B3.7 [MITO / NO APLICA]
- Sin efecto en la 13: `legacy-backends`, `resize-damage`, `glx-no-stencil`, `glx-no-rebind-pixmap`. Eliminadas: `glx-swap-method`, `vsync-aggressive`, `sw-opti`. `xrender-sync-fence`: solo NVIDIA.
- Driver `xf86-video-intel` y `TearFree`: no instalarlo; en un caso de lentitud con Intel lo que arregló fue quitarlo (https://github.com/yshui/picom/issues/585). Aquí no está instalado: bien.

---

## B4. Qt Quick / QML en GPU débil (Qt 6.12)

Todo **[CONFIRMADO]** en la documentación de Qt salvo lo marcado. Páginas: https://doc.qt.io/qt-6/qtquick-performance.html · https://doc.qt.io/qt-6/qtquick-visualcanvas-scenegraph-renderer.html · https://doc.qt.io/qt-6/qml-qtquick-item.html (leí su fuente en GitHub, `qt/qtdeclarative` rama 6.12, porque el sitio no respondía).

| Técnica | Coste real | Qué hacer |
|---|---|---|
| Mover `x`/`y`, `scale`, `rotation` | Barato: solo cambia una matriz | Es LA forma de animar |
| Animar `width`, `height`, `radius` | Regenera y resube geometría en cada fotograma | Solo en 1-2 piezas (dock → línea) |
| `opacity: 0` | No se dibuja, pero enlaces, animaciones y eventos siguen vivos | Al acabar de ocultar, `visible: false` |
| `visible: false` | La vía más rápida de no dibujar; los enlaces y animaciones siguen | Parar animaciones; si se usa poco, `Loader { active: false }` |
| Elemento fuera de pantalla o tapado | **Se dibuja igual**: Qt no descarta ni lo que queda fuera ni lo tapado | `visible: false` a cortina y cajón cerrados |
| `opacity` entre 0 y 1 en un grupo | Se aplica hijo a hijo y obliga a mezclar | Correcto si los hijos no se solapan |
| `layer.enabled` | Textura de ancho×alto×4 bytes (≈ 4 MB a pantalla completa) y pasada extra; suele costar MÁS que dibujar normal | Solo durante el fundido de algo complejo y quieto |
| `clip: true` | No es optimización: rompe el agrupado; girado usa stencil, peor | Uno en la lista grande sí; **nunca dentro del delegado** |
| `radius` > 0 | Activa suavizado y **todo** el rectángulo pasa a mezclarse | Bien en piezas pequeñas; en paneles grandes, radio 0 donde toca el borde |
| Imagen con algún píxel translúcido | Se mezcla entera | Fondo en JPG o sin canal alfa |
| Imagen mayor de lo mostrado | Memoria y ancho de banda | `sourceSize` al tamaño visible, `asynchronous: true` |
| `mipmap: true` | Sale del atlas y no se agrupa | Solo si se reduce mucho al animar |

### B4.1 Texto
- **Distance field (`Text.QtRendering`, de fábrica):** rápido y escala bien; el adecuado para lo que se mueve o cambia de escala.
- **`Text.NativeRendering`:** más nítido a tamaño pequeño, pero mal si se escala o anima. Solo texto quieto.
- **`Text.CurveRendering`:** menos memoria, más lento.
- `textFormat: Text.PlainText` siempre que se pueda. Cambiar un texto recalcula su disposición: nunca por fotograma.

### B4.2 Sombras y efectos
- **`RectangularShadow`** (QtQuick.Effects) rinde «mucho mejor» que una sombra difuminada general; `cached: true` si la sombra no cambia. Es la opción para tarjetas y dock.
- **`MultiEffect`:** activar solo lo usado, `visible: false` cuando no se vea, y no difuminar fuentes que se animan (recalcula en cada fotograma).

### B4.3 Animación
- Bucle de dibujo **por hilos** ya activo con Intel/Mesa (Qt solo lo veta en llvmpipe y nouveau). `OpacityAnimator`, `XAnimator`, `ScaleAnimator`… corren en el hilo de dibujo y no se frenan si la interfaz está ocupada. Límite: no tienen muelle y la propiedad se actualiza al final.
- Nada de JavaScript por fotograma en delegados. `anchors` mejor que enlaces calculados.
- `Window.color` en vez de un Rectangle de fondo entero.

### B4.4 Cómo medir (sin instalar nada)
- `QSG_INFO=1` (confirma bucle por hilos y GPU) · `QSG_RENDER_TIMING=1` (ms por fotograma; presupuesto a 60 Hz: 16,7) · `QSG_VISUALIZE=overdraw` / `batches` / `clip` / `changes` · `QSG_RENDERER_DEBUG=render` (número de lotes: objetivo < 10, la mayoría opacos).
- Son variables de entorno para un arranque de prueba; quitarlas al terminar, porque añaden trabajo.

### B4.5 [MITO]
- «`clip` acelera porque dibuja menos», «`layer.enabled` siempre es una caché que acelera», «`opacity: 0` equivale a no existir»: los tres los desmiente la documentación.

---

## B5. Núcleo y sistema

### B5.0 Dónde está el cuello de botella (leído en el equipo, 2 h 33 min encendido)
`/proc/pressure`, parte del tiempo en que alguna tarea esperaba: **CPU 20 %**, disco 1,0 %, memoria 0,6 %. Con uso real y agentes trabajando a la vez, así que es orientativo. Consecuencia: lo que más se notará es **gastar menos CPU**; los ajustes de disco y memoria tienen poco que ganar ahora. Repetir: `cat /proc/pressure/{cpu,io,memory}`.

### B5.1 Dar prioridad de frecuencia al panel y a picom (uclamp) — sin root
- **Qué:** decirle al núcleo que esas tareas necesitan frecuencia alta desde el primer instante, en vez de esperar a que schedutil suba.
- **Evidencia:** la documentación pone justo este caso (tarea gráfica corta que debe llegar a tiempo, en equipo poco potente): https://docs.kernel.org/scheduler/sched-util-clamp.html. El núcleo instalado lo trae, el gobernador es schedutil y el código permite que un usuario lo aplique a SUS procesos. Mecanismo [CONFIRMADO]; ganancia en este chip [PROBABLE], no hallé medidas.
- **Valor:** `uclampset -a -m 512 -p PID` para panel y picom; si se nota, probar 768. (512 es mi punto de partida; la documentación aconseja el mínimo que cumpla.)
- **Riesgo:** algo más de calor y batería. Los programas lanzados DESDE el panel heredan el ajuste; `-R` lo evita, pero entonces solo se quita reiniciando el proceso.
- **Comprobar:** `uclampset -p PID` y `QSG_RENDER_TIMING=1` antes y después. **Revertir:** `uclampset -a -m 0 -p PID` o reiniciar el proceso.

### B5.2 Gobernador `performance` enchufado — root, no toca arranque
- **Valor:** `echo performance | sudo tee /sys/devices/system/cpu/cpufreq/policy*/scaling_governor`. Revertir: lo mismo con `schedutil`, o reiniciar.
- **Evidencia:** en equipos de sobremesa la diferencia media es pequeña (Phoronix, alrededor del 1 % en un Ryzen: https://www.phoronix.com/review/amd-linux511-perfgov). Eso mide rendimiento sostenido, no respuesta a ráfagas; en este chip, [PROBABLE] y sin medir.
- **Riesgo:** más consumo y calor. Probar primero B5.1, que es más fino.

### B5.3 MGLRU: protección contra atascos por falta de memoria — root, no toca arranque
- **Valor:** `/sys/kernel/mm/lru_gen/min_ttl_ms` de `0` a `1000`.
- **Evidencia [CONFIRMADO]:** la documentación dice que 1000 suele eliminar los tirones intolerables por hiperpaginación. https://docs.kernel.org/admin-guide/mm/multigen_lru.html
- **Riesgo:** si no caben las páginas del último segundo, el núcleo **mata un proceso** (quizá el navegador). Hoy la presión de memoria es baja: es un seguro, no una mejora diaria.
- **Persistir:** línea `w /sys/kernel/mm/lru_gen/min_ttl_ms - - - - 1000` en `/etc/tmpfiles.d/`. **Revertir:** `0` y borrar la línea.

### B5.4 zswap y zram a la vez — root, no toca arranque
- **Qué pasa aquí:** zswap está encendido por defecto en este núcleo y se queda casi todo: 1.232 MB guardados en 265 MB, mientras zram solo tiene 0,8 MB. zram está de adorno.
- **Consejo habitual:** usar uno solo; la wiki de Arch recomienda apagar zswap si hay zram (lo vi en extractos de búsqueda, la wiki no me dejó entrar).
- **Valor:** `echo N | sudo tee /sys/module/zswap/parameters/enabled`; persistir con `w /sys/module/zswap/parameters/enabled - - - - N` en tmpfiles.d. Revertir: `Y`.
- **Beneficio esperado: pequeño.** La doble compresión solo ha ocurrido en 196 páginas. Interesa por limpieza y para cuando la memoria apriete. Lo ya guardado sale poco a poco. https://docs.kernel.org/admin-guide/mm/zswap.html

### B5.5 Opcionales de poca ganancia
- **THP:** `enabled` de `always` a `madvise` (`/sys/kernel/mm/transparent_hugepage/enabled`, root). La documentación avisa de que `always` puede gastar más memoria; hay 565 MB en páginas grandes. Puede restar algo de velocidad. [PROBABLE] https://docs.kernel.org/admin-guide/mm/transhuge.html
- **BFQ en la eMMC:** `echo bfq | sudo tee /sys/block/mmcblk0/queue/scheduler`; revertir con `mq-deadline`. El núcleo lo diseña para que las apps respondan con escrituras de fondo, pero gasta más CPU por operación; no hallé pruebas en eMMC y CachyOS usa mq-deadline para `mmcblk`. Con disco al 1 %, probar solo si se atasca al actualizar o copiar. https://docs.kernel.org/block/bfq-iosched.html
- **sched_ext (scx_bpfland, scx_lavd):** el núcleo lo soporta y se revierte parando el servicio, pero no encontré ninguna medida en 2 núcleos y añade un proceso propio. Experimento, no recomendación. https://github.com/sched-ext/scx
- **ananicy-cpp:** cambia prioridades según reglas; se declara en beta y no hallé medidas en equipos así. Mejor dar prioridad a mano a 2-3 procesos. https://gitlab.com/ananicy-cpp/ananicy-cpp

### B5.6 [MITO / NO APLICA]
- **`i915.enable_guc=2|3`:** el driver lo deja apagado a propósito antes de la generación 12; forzarlo marca el núcleo como «no seguro» y no hace falta para decodificar vídeo. https://github.com/gregkh/linux/blob/v6.18/drivers/gpu/drm/i915/gt/uc/intel_uc.c
- **`i915.enable_fbc=1`:** ya es el valor automático en este chip. https://github.com/gregkh/linux/blob/v6.18/drivers/gpu/drm/i915/display/intel_fbc.c
- **EPP / `energy_performance_preference`:** exige HWP, que este procesador no tiene. **power-profiles-daemon** solo encuentra un controlador de relleno: cambiar de perfil no cambia nada. https://docs.kernel.org/admin-guide/pm/intel_pstate.html
- **irqbalance:** 2 núcleos en un solo procesador, casi nada que repartir [PROBABLE]. **preload:** gasta la RAM que aquí falta [PROBABLE, sin fuente leída].
- **Desactivar mitigaciones de seguridad:** no; expone el equipo, y lleva navegador a diario.

### B5.7 Ya está bien: no tocar
swappiness 150 y page-cluster 0 · btrfs `noatime,compress=zstd:3,ssd,discard=async` · mq-deadline · MGLRU activo · GPU con mínimo de 350 MHz (ajuste propio ya existente en tmpfiles.d) · `nowatchdog` · driver modesetting. `fstrim.timer` sobra con `discard=async`, pero no molesta. No usar `autodefrag`. https://btrfs.readthedocs.io/en/latest/btrfs-man5.html

---

## C. NECESITA PERMISO DEL DUEÑO (arranque, montaje o límites de hardware)

Nada de esto es prioritario.

| Cambio | Toca | ¿Merece? |
|---|---|---|
| `i915.enable_psr=0` | Arranque | **Solo si la pantalla parpadea.** Caso real en esta familia (UHD 605) arreglado así: https://bugs.launchpad.net/bugs/1975621 . Sube algo el consumo |
| `zswap.enabled=0` | Arranque | No: B5.4 logra lo mismo sin tocarlo |
| `compress=zstd:1` | `/etc/fstab` | No ahora: menos CPU al escribir, pero el disco no es el freno. Un error en ese archivo impide arrancar |
| Quitar zram o el archivo swap (512 MB, sin uso) | Swap / fstab | No |
| Subir el límite de 6 W (RAPL) | Límite de potencia | No recomendado: es el máximo que declara el chip. Hay antecedentes en coreboot para el chip hermano Apollo Lake (solo vistos en extractos), nada confirmado para este. Riesgo de calor. Hasta ahora, 0 frenazos por temperatura |

Cortafuegos: ninguna recomendación lo toca.

---

## D. Lo que no pude comprobar

- La wiki de Arch rechaza el acceso automático; usé código y documentación de cada proyecto. doc.qt.io no respondía; leí su fuente.
- No abrí Chrome ni Firefox ni medí fps: cada ganancia hay que medirla en el equipo.
- Sin root no pude ver si FBC y PSR están en marcha ni el consumo real frente a los 6 W.
- No encontré medidas de terceros sobre este procesador para uclamp, BFQ, sched_ext ni picom glx/xrender.
