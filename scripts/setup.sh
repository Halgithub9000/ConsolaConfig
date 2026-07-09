#!/bin/bash

# =============================================================
# setup.sh - Configuración automática de Raspberry Pi
# para Game Launcher con X11
# =============================================================

set -e  # Detener si hay algún error

USUARIO="cerebrino"
HOME_DIR="/home/$USUARIO"
CONSOLA_DIR="$HOME_DIR/consola"
LOG_FILE="/tmp/setup.log"

echo "======================================"
echo " Setup Game Launcher - Raspberry Pi"
echo "======================================"
echo ""

# Verificar que se ejecuta como root
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Este script debe ejecutarse como root."
    echo "Usa: sudo bash scripts/setup.sh"
    exit 1
fi

echo "[1/6] Actualizando sistema e instalando dependencias..."
apt update -y >> "$LOG_FILE" 2>&1
apt install -y xorg openbox xauth xinit \
               python3 python3-venv python3-pip \
               libsdl2-dev libsdl2-image-dev libsdl2-mixer-dev libsdl2-ttf-dev >> "$LOG_FILE" 2>&1
echo "      OK"

echo "[2/6] Configurando autologin en tty1 para $USUARIO..."
mkdir -p /etc/systemd/system/getty@tty1.service.d/
cat > /etc/systemd/system/getty@tty1.service.d/override.conf << EOF
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin $USUARIO --noclear %I linux
EOF
systemctl daemon-reload >> "$LOG_FILE" 2>&1
echo "      OK"

echo "[3/6] Creando script de inicio /etc/profile.d/launcher.sh..."
cat > /etc/profile.d/launcher.sh << 'EOF'
#!/bin/bash

if [ -z "$SSH_CONNECTION" ] && [ -z "$DISPLAY" ]; then
    cd /home/cerebrino/consola
    DISPLAY=:0 SDL_VIDEODRIVER=x11 /usr/bin/startx /home/cerebrino/.xinitrc >> /tmp/launcher.log 2>&1 &
fi
EOF
chmod +x /etc/profile.d/launcher.sh
echo "      OK"

echo "[4/6] Creando ~/.xinitrc para $USUARIO..."
cat > "$HOME_DIR/.xinitrc" << 'EOF'
#!/bin/bash

cd /home/cerebrino/consola
source venv/bin/activate
python game-launcher/main.py >> /tmp/launcher-app.log 2>&1

# Si llega aquí, la app terminó
sleep 5
EOF
chmod +x "$HOME_DIR/.xinitrc"
chown "$USUARIO:$USUARIO" "$HOME_DIR/.xinitrc"
echo "      OK"

echo "[5/6] Verificando estructura de directorios..."
if [ ! -d "$CONSOLA_DIR" ]; then
    echo "      ADVERTENCIA: $CONSOLA_DIR no existe."
    echo "      Crea la carpeta y clona tu proyecto antes de reiniciar."
else
    echo "      OK - $CONSOLA_DIR existe"
fi

if [ ! -d "$CONSOLA_DIR/venv" ]; then
    echo "      ADVERTENCIA: virtualenv no encontrado en $CONSOLA_DIR/venv"
    echo "      Ejecuta: python3 -m venv $CONSOLA_DIR/venv"
else
    echo "      OK - virtualenv encontrado"
fi

if [ ! -f "$CONSOLA_DIR/game-launcher/main.py" ]; then
    echo "      ADVERTENCIA: game-launcher/main.py no encontrado"
    echo "      Asegúrate de que el proyecto esté clonado en $CONSOLA_DIR"
else
    echo "      OK - main.py encontrado"
fi

echo "[6/6] Verificando configuraciones..."
echo "      /etc/profile.d/launcher.sh:"
ls -la /etc/profile.d/launcher.sh
echo "      ~/.xinitrc:"
ls -la "$HOME_DIR/.xinitrc"

echo ""
echo "======================================"
echo " Setup completado!"
echo "======================================"
echo ""
echo " Logs de esta instalación: $LOG_FILE"
echo " Logs de X11 al iniciar:   /tmp/launcher.log"
echo " Logs del launcher:        /tmp/launcher-app.log"
echo ""
echo " Para aplicar los cambios, reinicia la Pi:"
echo " sudo reboot"
echo ""
