# Custom replic HyperOS · low cost

Un escritorio inspirado en HyperOS para portátiles modestos, hecho sobre **XFCE + quickshell + picom** en EndeavourOS (Arch). También es el registro de todos los cambios hechos en el sistema del equipo donde se desarrolla.

Está pensado y medido en un **HP Stream 14** (Celeron N4000 de 2 núcleos sin AVX, 8 GB de RAM, eMMC, Intel UHD 600, 1366×768).

> Proyecto personal, sin relación con Xiaomi. HyperOS, MiSans y sus iconos son de Xiaomi y **no** se incluyen aquí.

## Qué trae

| Parte | Dónde está |
|---|---|
| Barra superior, dock, cajón, centro de control, avisos y Alt+Tab | `usuario/.config/quickshell/hyperos` |
| Animaciones de ventanas (minimizar hacia el icono) | `usuario/.config/picom`, `usuario/setup/minimizar.py` |
| Inicio de sesión propio, como el bloqueo de la tablet (Qt 6 + LightDM) | `usuario/.local/share/hyperos/entrada` |
| Pantalla de bloqueo a juego | `usuario/.local/share/hyperos/hyper-reloj.c`, `usuario/.config/gtk-3.0/gtk.css` |
| Iconos sueltos (sin placa blanca) y nítidos en pantallas de poca resolución | `usuario/.local/share/hyperos/iconos.py`, `iconos-comunes.py`, `franjas.c` |
| Parche de picom: no dibuja lo tapado | `usuario/.local/share/hyperos/picom` |
| Ajustes y gestor de archivos propios (Qt 6) | `usuario/.local/share/hyperos/ajustes` y `archivos` |
| Scroll con el teclado, avisos de agentes, avisos de batería | `usuario/setup/teclas-raton.c`, `usuario/.local/bin` |
| Preferencia para Chrome sobre los agentes de IA, revisión de píxeles | `usuario/setup/agentes`, `usuario/setup/pixeles.c` |
| Batería, potencia, touchpad y memoria | `sistema/`, `usuario/setup/bateria`, `usuario/setup/potencia` |
| Atajos, marcos y barra de XFCE (oculta) | `xfce/` |
| Medidas y fuentes consultadas | `documentos/investigacion.md` |

La lista de cambios del sistema, con su motivo y cómo deshacer cada uno, está en [CAMBIOS.md](CAMBIOS.md).

## Instalar

```bash
./instalar.sh                  # solo muestra qué cambiaría
./instalar.sh --usuario        # carpeta personal; guarda antes lo que haya
sudo ./instalar.sh --sistema   # sistema; no activa ningún servicio
```

- **Paquetes:** `paquetes.txt` y `paquetes-aur.txt` son la lista completa del equipo de origen, no el mínimo necesario. El instalador no instala paquetes. Lo esencial es `quickshell picom qt6-shadertools papirus-icon-theme adw-gtk-theme ttf-material-symbols-variable xfce4-genmon-plugin xfce4-docklike-plugin rofi rofi-emoji maim xdotool gcc pkgconf`.
- **Programas en Qt:** se compilan aparte con `compilar.sh`, en las carpetas `ajustes`, `archivos` y `entrada` de `~/.local/share/hyperos`. Tardan varios minutos.
- **XFCE:** cierra la sesión y, desde una consola, copia los `.xml` de `xfce/` a `~/.config/xfce4/xfconf/xfce-perchannel-xml/` y `xfce/panel/` a `~/.config/xfce4/panel/`. Cambia antes `@HOME@` por tu carpeta personal.
- **Letra:** descarga MiSans Latin desde la web de Xiaomi. Sin ella se usa otra letra del sistema.
- **Iconos:** se generan en tu equipo con `iconos.py` e `iconos-comunes.py`, a partir de Papirus y de tus programas.

### Piezas atadas al HP Stream 14 (placa 84EC)

`bateria-real`, `potencia-cpu`, `limite-chip` y `touchpad-modo-raton` tocan hardware concreto. El instalador las omite en otros modelos. **No las copies a mano a otro equipo.**

## Llevar el control de los cambios

```bash
./recoger.sh          # trae el estado actual del equipo al repositorio
git diff              # qué ha cambiado
git commit -am "..."  # se revisa que no haya datos privados
git push
```

`lista.txt` dice qué se guarda. Para seguir un archivo nuevo, añade una línea.

`revisa-privado.sh` se ejecuta antes de cada commit y lo detiene si encuentra claves, correos, nombres de redes wifi, el nombre del equipo o rutas personales. Tras clonar el repositorio hay que activarlo una vez:

```bash
git config core.hooksPath .githooks
```

Para añadir palabras que nunca deban salir, escríbelas en `~/.config/repo-privado.txt`, una por línea.

## Qué se deja fuera

El fondo de pantalla, las redes, los marcadores, los perfiles de navegador, los iconos y letras de terceros, los programas ya compilados y las pruebas de desarrollo.
