# Cambios hechos en el sistema

Punto de partida: EndeavourOS con XFCE recién instalado, diciembre de 2026. Los archivos citados están en `sistema/` con la misma ruta.

## Hardware (solo HP Stream 14, placa 84EC)

| Cambio | Por qué | Deshacer |
|---|---|---|
| **Porcentaje de batería real** · `bateria-real.service` | El controlador de la placa deja la carga clavada en 100 %. Se carga en marcha una tabla ACPI que le pregunta al chip de la propia batería. No toca el BIOS ni el arranque. | `sudo systemctl disable --now bateria-real` |
| **Procesador a 9 W** · `potencia-cpu.service` | De fábrica se limita a 6 W. Sostiene 2,49 GHz en vez de 1,79 con el cargador puesto. Baja a 7,5 o 6 W por temperatura, y a 6 W con batería. | `sudo systemctl disable --now potencia-cpu` |
| **Touchpad en modo ratón** · `touchpad-modo-raton.service` | En el modo normal genera toques fantasma. Se pierden los gestos. | `sudo systemctl disable --now touchpad-modo-raton` |

## Memoria y fluidez

| Cambio | Por qué | Deshacer |
|---|---|---|
| **zram** · `/etc/systemd/zram-generator.conf` | Memoria comprimida de hasta 4 GB. | Borrar el archivo y reiniciar |
| **Memoria y disco** · `/etc/sysctl.d/99-hyperos-fluidez.conf` | Usa pronto la memoria comprimida y escribe en tandas pequeñas para evitar tirones. | Borrar el archivo y reiniciar |
| **Gráfica y memoria** · `/etc/tmpfiles.d/hyperos-fluidez.conf` | Mínimo de 350 MHz en la gráfica al trabajar; protege lo usado en el último segundo. | Borrar el archivo y reiniciar |
| **Prioridad del panel** · `/etc/security/limits.d/90-hyperos.conf` | Permite dar prioridad al panel y al compositor. | Borrar el archivo y volver a entrar |

## Escritorio y teclado

| Cambio | Por qué | Deshacer |
|---|---|---|
| **Atajos** · `teclas-raton.service`, `70-uinput-rueda.rules`, `uinput.conf` | AltGr + flechas hace scroll; Ctrl + Alt + 2 escribe @. | Quitar `~/.config/autostart/teclas-raton.desktop` y los dos archivos de `/etc` |
| **Pantalla de inicio** · `/etc/lightdm/slick-greeter.conf` | Mismo aspecto que el escritorio. | Restaurar el del paquete |
| **Pesos de MiSans** · `/etc/fonts/conf.d/09-misans-pesos.conf` | Que cada grosor de la letra se elija bien. | Borrar el archivo |
| **Ajustes del fondo** · `/usr/local/bin/xfdesktop-settings` | El clic derecho en el escritorio abre los ajustes propios. | Borrar el archivo |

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

- `bateria-real` tras reiniciar, tras suspender y con el núcleo 7.3. Con el 7.3 solo se ha contrastado con su código fuente.
- `potencia-cpu` tras reiniciar y tras suspender.
