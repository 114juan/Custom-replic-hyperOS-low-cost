# Cambios hechos en el sistema

Punto de partida: EndeavourOS con XFCE recién instalado, diciembre de 2026. Los archivos citados están en `sistema/` con la misma ruta.

## Hardware (solo HP Stream 14, placa 84EC)

| Cambio | Por qué | Deshacer |
|---|---|---|
| **Porcentaje de batería real** · `bateria-real.service` | El controlador de la placa deja la carga clavada en 100 %. Se carga en marcha una tabla ACPI que le pregunta al chip de la propia batería. No toca el BIOS ni el arranque. | `sudo systemctl disable --now bateria-real` |
| **Procesador a 9 W** · `potencia-cpu.service` | De fábrica se limita a 6 W. Sostiene 2,49 GHz en vez de 1,79 con el cargador puesto. Baja a 7,5 W (placa a 63 °C o chip a 80 °C), a 6 W (66 u 85 °C) y a 6 W con batería. Al desplazarse por una página en Chrome, de 41 a 57 cuadros por segundo. El primer tope, 50 °C en la placa, dejaba el refuerzo sin efecto: en uso normal ronda los 60 °C. | `sudo systemctl disable --now potencia-cpu` |
| **Touchpad en modo ratón** · `touchpad-modo-raton.service` | En el modo normal genera toques fantasma. Se pierden los gestos. | `sudo systemctl disable --now touchpad-modo-raton` |

## Memoria y fluidez

| Cambio | Por qué | Deshacer |
|---|---|---|
| **zram** · `/etc/systemd/zram-generator.conf` | Memoria comprimida de hasta 4 GB. | Borrar el archivo y reiniciar |
| **Memoria y disco** · `/etc/sysctl.d/99-hyperos-fluidez.conf` | Usa pronto la memoria comprimida y escribe en tandas pequeñas para evitar tirones; el núcleo deja de reordenar la memoria por su cuenta (lo hace solo si alguien lo necesita). | Borrar el archivo y reiniciar |
| **Gráfica y memoria** · `/etc/tmpfiles.d/hyperos-fluidez.conf` | Mínimo de 350 MHz en la gráfica al trabajar; protege lo usado en el último segundo. | Borrar el archivo y reiniciar |
| **Prioridad del panel** · `/etc/security/limits.d/90-hyperos.conf` | Permite dar prioridad al panel y al compositor. | Borrar el archivo y volver a entrar |
| **Preferencia para Chrome** · `agentes-suave.service` y `agentes.slice` (de usuario) | Aparta lo pesado que lanzan los agentes de IA a un grupo con peso mínimo. Con dos tareas a tope, los cuadros perdidos en Chrome bajan del 45 al 17 %. `nice` no basta: Chrome está en otro grupo de systemd y solo cuenta el peso del grupo. | `systemctl --user disable --now agentes-suave` |
| **Claude Code sin animaciones** · `prefersReducedMotion` en `~/.claude/settings.json` (no se guarda aquí) | Redibujaban la terminal sin parar: de un 10 a un 1 % de un núcleo. | Quitar esa línea |

## Escritorio y teclado

| Cambio | Por qué | Deshacer |
|---|---|---|
| **Atajos** · `teclas-raton.service`, `70-uinput-rueda.rules`, `uinput.conf` | AltGr + flechas hace scroll; Ctrl + Alt + 2 escribe @. | Quitar `~/.config/autostart/teclas-raton.desktop` y los dos archivos de `/etc` |
| **Barra superior propia** · en el panel (`Franja.qml`, `Gota.qml`) | Como la de la tablet: toma el color de la ventana de debajo, enseña lo que suena y se despliega. La de XFCE queda oculta, no quitada: `output-name` = `ninguna` en `xfce4-panel.xml`. | `xfconf-query -c xfce4-panel -p /panels/panel-1/output-name -r` |
| **Sin `xfce4-clipman` al arrancar** · `~/.config/autostart/xfce4-clipman-plugin-autostart.desktop` con `Hidden=true` | A veces se bloquea y congela a cualquier programa que pregunte por el portapapeles. Lo copiado lo conserva `xfsettingsd` y el historial lo lleva el panel (Win + V). | Quitar esa línea |
| **Inicio de sesión propio** · `greeter-session=hyper-entrada` en `/etc/lightdm/lightdm.conf`, `/usr/local/lib/hyper-entrada/`, `/usr/local/bin/hyper-entrada-sesion` | Igual que la pantalla de bloqueo de la tablet: negro, hora fina, carita y estado. Si se cae, se cuelga o no pinta en 12 s, abre solo el de fábrica. | `sudo bash ~/.local/share/hyperos/entrada/instala.sh --quita` |
| **Inicio de reserva** · `/etc/lightdm/slick-greeter.conf` | El de fábrica, con el aspecto del escritorio. No quitar `lightdm-slick-greeter`: es la salida de emergencia. | Restaurar el del paquete |
| **Pantalla de bloqueo** · `hyper-reloj` en `/usr/lib/xfce4-screensaver/` y su bloque en `~/.config/gtk-3.0/gtk.css` | Mismo diseño que el inicio de sesión. | Restaurar los dos archivos |
| **Letra por franjas** · `~/.config/fontconfig/conf.d/09-hyper-franjas.conf` y `xsettings /Xft/RGBA` = `rgb` | A 112 ppp la letra solo en grises se ve pixelada; así usa las tres franjas de color de cada píxel. | Borrar el archivo y poner `none` |
| **Compositor con parche** · `~/.local/share/hyperos/picom/` | El de fábrica dibuja también lo que tapan las ventanas maximizadas. Con 4 maximizadas, de 187 a 61 ms de gráfica por segundo. | Borrar la carpeta y cerrar picom: se usa el del sistema |
| **Avisos de conexión de `nm-applet`** desactivados | Los da el panel con una píldora. | `gsettings reset org.gnome.nm-applet disable-connected-notifications` (y `disable-disconnected-notifications`) |
| **Pesos de MiSans** · `/etc/fonts/conf.d/09-misans-pesos.conf` | Que cada grosor de la letra se elija bien. | Borrar el archivo |
| **Ajustes del fondo** · `/usr/local/bin/xfdesktop-settings` | El clic derecho en el escritorio abre los ajustes propios. | Borrar el archivo |

## Herramientas

| Orden | Para qué |
|---|---|
| `pixeles` | Colores lisos para revisar la pantalla. Un clic sobre una línea o un punto atascado hace parpadear esa franja 20 minutos. **Parpadea: no usar con epilepsia fotosensible.** |
| `pixeles reinicia` | Apaga el panel 4 segundos y lo vuelve a encender. |

## Programas y red

| Cambio | Por qué | Deshacer |
|---|---|---|
| **Servidores de paquetes** · `/etc/pacman.d/mirrorlist` | `archlinux.org` no responde desde esta red. | Restaurar `mirrorlist.bak` |
| **Chrome** · `/usr/share/google-chrome/extensions/` | Instala uBlock Origin Lite: una página de noticias pasó de no acabar en 13 s a cargar en unos 5. | Borrar el archivo `.json` |
| **Apagados a propósito** | `sshd`, `tailscaled`, `cloudflared` y WireGuard están instalados pero no se inician. | — |

## Comprobar que todo sigue en pie

```bash
comprueba-equipo
```

## Pendiente de probar

- El inicio de sesión propio en un arranque real: se ha probado en una pantalla virtual y con una copia aparte de LightDM.
- La píldora de auriculares con unos auriculares de verdad.
- `bateria-real` tras reiniciar, tras suspender y con el núcleo 7.3. Con el 7.3 solo se ha contrastado con su código fuente.
- `potencia-cpu` y `agentes-suave` tras reiniciar y tras suspender.
- `pixeles reinicia` en la pantalla real.
