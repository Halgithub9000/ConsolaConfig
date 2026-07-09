# Configuración de Raspberry Pi para Game Launcher con X11

## Objetivo
Configurar una Raspberry Pi para que al iniciar, automáticamente abra una sesión X11 y ejecute un game-launcher en Python.

## Requisitos Previos
- Raspberry Pi con Debian/Raspbian
- Acceso root o sudo
- Usuario `cerebrino` creado

## Instalaciones del Sistema

### 1. Instalar X11 y Openbox
```bash
sudo apt update
sudo apt install -y xorg openbox xauth xinit
```

### 2. Instalar Python y Virtualenv
```bash
sudo apt install -y python3 python3-venv python3-pip
```

### 3. Instalar SDL2 (para pygame/librerías gráficas)
```bash
sudo apt install -y libsdl2-dev libsdl2-image-dev libsdl2-mixer-dev libsdl2-ttf-dev
```

## Configuraciones del Sistema

### 1. Autologin en tty1
Configura que cerebrino inicie sesión automáticamente en tty1:

```bash
sudo mkdir -p /etc/systemd/system/getty@tty1.service.d/
sudo nano /etc/systemd/system/getty@tty1.service.d/override.conf
```

Pega:
```ini
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin cerebrino --noclear %I linux
```

Guarda: `Ctrl+O` + `Enter`, `Ctrl+X`.

Recarga systemd:
```bash
sudo systemctl daemon-reload
```

### 2. Script de Inicio (launcher.sh)
Crea el script que inicia X11 y el launcher:

```bash
sudo nano /etc/profile.d/launcher.sh
```

Pega:
```bash
#!/bin/bash

if [ -z "$SSH_CONNECTION" ] && [ -z "$DISPLAY" ]; then
    cd /home/cerebrino/consola
    DISPLAY=:0 SDL_VIDEODRIVER=x11 /usr/bin/startx /home/cerebrino/.xinitrc >> /tmp/launcher.log 2>&1 &
fi
```

Guarda: `Ctrl+O` + `Enter`, `Ctrl+X`.

Hazlo ejecutable:
```bash
sudo chmod +x /etc/profile.d/launcher.sh
```

### 3. Configuración de X11 (.xinitrc)
Crea el archivo que ejecuta el launcher en el home de cerebrino:

```bash
nano ~/.xinitrc
```

Pega:
```bash
#!/bin/bash

cd /home/cerebrino/consola
source venv/bin/activate
python game-launcher/main.py >> /tmp/launcher-app.log 2>&1

# Si llega aquí, la app terminó. Reinicia X
sleep 5
```

Guarda: `Ctrl+O` + `Enter`, `Ctrl+X`.

Hazlo ejecutable:
```bash
chmod +x ~/.xinitrc
```

## Estructura de Directorios Esperada

```
/home/cerebrino/
├── consola/
│   ├── venv/                    # Virtualenv con dependencias
│   │   ├── bin/
│   │   ├── lib/
│   │   └── ...
│   ├── game-launcher/
│   │   ├── main.py
│   │   ├── assets/
│   │   └── ...
│   └── ...
├── .xinitrc                     # Script de inicio de X11
└── .bashrc
```

## Configuración de Virtualenv (Una sola vez)

En `/home/cerebrino/consola/`:

```bash
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip
pip install pygame  # O las librerías que necesite tu launcher
```

## Verificación

### 1. Verificar que launcher.sh existe y es ejecutable
```bash
cat /etc/profile.d/launcher.sh
ls -la /etc/profile.d/launcher.sh
```

Debe mostrar permisos con `x` (ejecutable).

### 2. Verificar que .xinitrc existe y es ejecutable
```bash
ls -la ~/.xinitrc
```

Debe mostrar: `-rwxrwxr-x 1 cerebrino cerebrino ...`

### 3. Verificar que virtualenv existe
```bash
ls -la ~/consola/venv/bin/activate
```

## Flujo de Inicio

1. **Pi arranca** → systemd inicia getty@tty1
2. **Autologin** → cerebrino inicia sesión automáticamente en tty1
3. **Shell profile** → se ejecuta `/etc/profile.d/launcher.sh`
4. **Detección** → launcher.sh verifica que NO hay SSH y no hay DISPLAY
5. **Inicio de X11** → lanza `startx /home/cerebrino/.xinitrc`
6. **X Server** → inicia Xorg en display :0
7. **xinit** → ejecuta `~/.xinitrc` con las variables de entorno de X
8. **xinitrc** → activa virtualenv y ejecuta `game-launcher/main.py`
9. **Launcher** → abre en X11 con `SDL_VIDEODRIVER=x11`

## Logs y Debugging

### Ver logs de X11
```bash
cat /tmp/launcher.log
```

### Ver logs del launcher
```bash
cat /tmp/launcher-app.log
```

### Ver logs de Xorg completos
```bash
cat /var/log/Xorg.0.log
```

### Ver procesos corriendo
```bash
ps aux | grep -E "(startx|Xorg|game-launcher|python)"
```

### Ver si X está disponible
```bash
echo $DISPLAY
```

Debe mostrar: `:0`

## Solución de Problemas

### X no inicia
**Verificar:**
```bash
cat /tmp/launcher.log
cat /var/log/Xorg.0.log
```

### Launcher no se ejecuta pero X inicia
**Síntoma:** Xorg corre pero no aparece el launcher

**Verificar:**
```bash
cat /tmp/launcher-app.log
```

**Posibles causas:**
- Virtualenv no existe: `ls -la ~/consola/venv/`
- main.py no existe: `ls -la ~/consola/game-launcher/main.py`
- Dependencias faltantes: `~/consola/venv/bin/pip list`

### SSH detiene el launcher
**Síntoma:** Cuando conecto por SSH, se detiene el launcher

**Esperado:** `launcher.sh` detecta SSH en `SSH_CONNECTION` y NO inicia X

**Si quieres forzar X incluso con SSH:**
Edita `/etc/profile.d/launcher.sh` y quita la condición de `SSH_CONNECTION`.

## Reinicio

Para reiniciar la Pi (si algo sale mal):

```bash
sudo reboot
```

## Detener el Launcher Manualmente

```bash
pkill -f "game-launcher"
pkill -f "Xorg"
pkill startx
```

## Variables de Entorno Importantes

- `DISPLAY=:0` → X11 display number
- `SDL_VIDEODRIVER=x11` → Fuerza SDL a usar X11 (no framebuffer)
- `HOME=/home/cerebrino` → Home del usuario (para `~/.xinitrc`)

## Rollback

Si algo sale mal y quieres volver a estado anterior:

```bash
sudo rm /etc/profile.d/launcher.sh
rm ~/.xinitrc
sudo systemctl daemon-reload
sudo reboot
```

## Próximos Pasos

- Verifica que `~/consola/game-launcher/main.py` existe
- Instala todas las dependencias Python: `pip install -r requirements.txt`
- Prueba el launcher manualmente: `python game-launcher/main.py`
- Una vez funcione, reinicia la Pi: `sudo reboot`

## Script Automatizado

Existe un script que automatiza toda esta configuración. Ver `scripts/setup.sh` para más detalles.
