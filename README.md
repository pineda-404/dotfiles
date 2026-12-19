# dotfiles

personal configurations managed with [gnu stow](https://www.gnu.org/software/stow/).

## Scripts personales

`install.sh` enlaza los archivos de `scripts/.local/bin/` en `~/.local/bin/`. Así quedan disponibles lanzadores como `rofi-pdf` y `rofi-files`. Los cambios en un script enlazado también se reflejan en el repositorio local.

### Recuperación automática de Ethernet

`ethernet-automatico` reactiva el perfil cableado de NetworkManager después de tres comprobaciones fallidas consecutivas. El temporizador se activa por separado. Requiere systemd, NetworkManager, Bash, iproute2 y curl con soporte para `--interface if!...`.

**Al clonar o reinstalar**, conecta el cable y consulta las conexiones activas:

```sh
nmcli -f NAME,UUID,TYPE,DEVICE connection show --active
```

Identifica el perfil Ethernet que quieras recuperar. El script incluye los valores originales del escritorio Fedora: interfaz `enp5s0` y perfil `3013d6c2-9fda-347c-ad1c-fb166e9f53d6`. Si ambos coinciden, puedes usarlo directamente. Después de formatear, comprueba también el UUID aunque la tarjeta sea la misma.

Si cambia alguno, crea o edita el archivo **local del equipo** con `sudoedit /etc/ethernet-automatico.conf`. Escribe en la primera línea el dispositivo y el UUID de la misma fila de `nmcli`, separados por un espacio. Ejemplo de formato:

```text
enp5s0 3013d6c2-9fda-347c-ad1c-fb166e9f53d6
```

Este archivo queda fuera de Git. El script lo lee en cada ejecución. En una laptop que solo use Wi-Fi, puedes omitir la activación del temporizador.

Con el cable conectado, prueba la salida a Internet y, si quieres activar la recuperación en ese equipo, instala el servicio:

```sh
~/.local/bin/ethernet-automatico probar
sudo ~/.local/bin/ethernet-automatico instalar
systemctl is-active ethernet-automatico.timer
```

La instalación copia el script a `/usr/local/sbin/ethernet-automatico`. Si actualizas el script desde Git, vuelve a ejecutar el comando de instalación para actualizar esa copia. Los ajustes de `/etc/ethernet-automatico.conf` se conservan.
