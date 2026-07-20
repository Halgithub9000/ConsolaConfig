# Configuración Raspberry Pi OS Lite - Sistema Headless

## 📌 Nota Importante

Esta guía es **específica para Raspberry Pi OS Lite** (sin interfaz gráfica).  
Si estás usando la versión Desktop, consulta la documentación principal.

---

## 🎯 ¿Qué es Headless?

**Headless** significa:
- ❌ Sin monitor conectado
- ❌ Sin teclado y ratón
- ❌ Sin interfaz gráfica (GUI)
- ✅ Control remoto por SSH
- ✅ Línea de comandos únicamente

---

## 🚀 Paso 1: Preparación Inicial (Primera Vez)

### 1.1 Descargar Raspberry Pi OS Lite

```bash
# Descargar desde:
https://www.raspberrypi.com/software/operating-systems/

# Seleccionar:
# → Raspberry Pi OS (other)
# → Raspberry Pi OS Lite (32-bit) o (64-bit)
```

### 1.2 Grabar imagen en SD

```bash
# Con Raspberry Pi Imager (más fácil):
https://www.raspberrypi.com/software/

# O con línea de comandos (Linux/Mac):
sudo dd if=2024-XX-XX-raspios-lite-arm64.img of=/dev/sdX bs=4M
sync
```

### 1.3 Habilitar SSH antes del primer arranque

**Después de grabar, ANTES de insertar en RPi:**

```bash
# Windows (desde PowerShell como admin):
New-Item E:\ssh

# Linux/Mac:
touch /media/tu_usuario/boot/ssh
```

**O usar Raspberry Pi Imager:**
- Configuración (ruedita) → Habilitar SSH → Usar contraseña

---

## 🔌 Paso 2: Conexión por SSH (Acceso Remoto)

### 2.1 Conectar Raspberry Pi a red

**Opción A: Ethernet (Recomendado)**
```
Conectar cable Ethernet → funciona automáticamente
```

**Opción B: WiFi**
```bash
# Editar antes del primer arranque:
# Archivo: /media/tu_usuario/rootfs/etc/wpa_supplicant/wpa_supplicant.conf

network={
    ssid="TU_WIFI_SSID"
    psk="TU_PASSWORD"
    key_mgmt=WPA-PSK
}
```

### 2.2 Encontrar la IP de Raspberry Pi

```bash
# Desde tu PC (Linux/Mac):
nmap -sn 192.168.1.0/24 | grep -i raspberry

# O escanear puertos:
arp -a | grep -i b8:27:eb

# O desde el router/modem:
# - Acceder a la interfaz web del router
# - Buscar en "Dispositivos conectados"
# - Buscar "raspberrypi" o dirección MAC que empiece con "b8:27:eb"
```

### 2.3 Conectarse por SSH

```bash
# Usuario por defecto: pi
# Contraseña por defecto: raspberry

ssh pi@192.168.1.XXX
# Ingresar contraseña: raspberry

# Cambiar contraseña:
passwd
```

---

## 🔧 Paso 3: Configuración Inicial del Sistema

### 3.1 Actualizar el sistema

```bash
sudo apt update
sudo apt upgrade -y
sudo apt autoremove -y
```

### 3.2 Configurar zona horaria y locales

```bash
# Configuración interactiva
sudo raspi-config

# Opciones a cambiar:
# 1. System Options → S1 Wireless LAN (si usas WiFi)
# 2. Localisation Options → L1 Locale (español)
# 3. Localisation Options → L2 Timezone (tu zona)
# 4. Finish

# Salir escribiendo: exit
```

### 3.3 Expandir sistema de archivos (importante)

```bash
# En raspi-config:
# 6. Advanced Options → A1 Expand Filesystem
# Luego rebootear:
sudo reboot
```

---

## 📱 Paso 4: Instalar Bluetooth y Dependencias

### 4.1 Instalar paquetes necesarios

```bash
# Conectarse nuevamente por SSH después del reboot
ssh pi@192.168.1.XXX

# Instalar Bluetooth
sudo apt install -y bluetooth bluez libbluetooth-dev

# Instalar Python y dependencias
sudo apt install -y python3-dev python3-pip libglib2.0-dev

# Instalar PyBluez
pip3 install pybluez

# Habilitar Bluetooth
sudo systemctl enable bluetooth
sudo systemctl start bluetooth

# Verificar estado
sudo systemctl status bluetooth
# Debe mostrar: active (running)
```

### 4.2 Verificar Bluetooth

```bash
# Ver si el módulo está disponible
hciconfig

# Debe mostrar algo como:
# hci0:   Type: Primary  Bus: UART
#         UP RUNNING
#         BD Address: B8:27:EB:AB:CD:EF  ACL MTU: 310:10  SCO MTU: 64:8
#         UP RUNNING RX bytes:1234 TX bytes:5678
```

### 4.3 Permitir escaneo de Bluetooth sin sudo (opcional)

```bash
# Para ejecutar bluetooth sin necesidad de sudo:
sudo setcap cap_net_raw+ep /usr/bin/python3.x

# Reemplazar x por tu versión de Python (ej: 3.9, 3.11)
python3 --version
```

---

## 📁 Paso 5: Crear Estructura de Carpetas

### 5.1 Crear directorios

```bash
# Crear directorio principal
mkdir -p ~/ConsolaConfig
mkdir -p ~/game-launcher
mkdir -p ~/wearable-logs

# Crear subdirectorios para scripts
cd ~/ConsolaConfig
mkdir -p scripts
mkdir -p config
mkdir -p logs

# Ver estructura
tree ~
# Si no está instalado: sudo apt install -y tree
```

### 5.2 Permisos

```bash
# Dar permisos de ejecución
chmod -R 755 ~/ConsolaConfig
chmod -R 755 ~/game-launcher
```

---

## 📝 Paso 6: Instalar Scripts Python

### 6.1 Crear archivo: `mpu6050_bluetooth.py`

```bash
cd ~/ConsolaConfig
nano mpu6050_bluetooth.py
```

**Pegar el código del cliente Bluetooth** (ver WEARABLE_MPU6050_V1.md)

Guardar: `Ctrl+X`, `Y`, `Enter`

### 6.2 Crear archivo: `gesture_detector.py`

```bash
nano gesture_detector.py
```

**Pegar el código del detector de gestos** (ver WEARABLE_MPU6050_V1.md)

Guardar: `Ctrl+X`, `Y`, `Enter`

### 6.3 Crear archivo: `test_bluetooth.py`

```bash
nano test_bluetooth.py
```

**Pegar el código de prueba** (ver WEARABLE_MPU6050_V1.md)

Guardar: `Ctrl+X`, `Y`, `Enter`

### 6.4 Dar permisos de ejecución

```bash
chmod +x ~/ConsolaConfig/*.py
```

---

## 🧪 Paso 7: Probar el Sistema

### 7.1 Verificar que todo está instalado

```bash
# Verificar Python
python3 --version
# Debe ser 3.7 o superior

# Verificar PyBluez
python3 -c "import bluetooth; print('✅ PyBluez OK')"

# Verificar Bluetooth
hciconfig
# Debe mostrar hci0 UP RUNNING
```

### 7.2 Ejecutar prueba

```bash
# Encender el ESP32 con el código del wearable

# Ejecutar test
cd ~/ConsolaConfig
python3 test_bluetooth.py

# Debe mostrar:
# 🔍 Buscando: MPU6050_Wearable
# (esto toma 10-15 segundos...)
# 📱 Encontrados: X dispositivos
# ...
# ✅ ¡Encontrado!
# 🔗 Conectando a XX:XX:XX:XX:XX:XX...
# ✅ Conectado!
```

### 7.3 Verificar datos

```bash
# Si la prueba funcionó, deberías ver:
# WEARABLE MPU6050 - TEST
#
#   ▶ 🏄 Surfer Rehab
#     🎮 Juego 2
#     🎯 Juego 3
#     🚪 Salir
#
# Cursor: (400, 300)
# 📱 Bluetooth conectado

# Ctrl+C para salir
```

---

## 🔄 Paso 8: Automatizar Inicio (Opcional)

### 8.1 Crear servicio systemd

```bash
sudo nano /etc/systemd/system/wearable.service
```

**Pegar esto:**

```ini
[Unit]
Description=Wearable MPU6050 Control System
After=network.target bluetooth.service
Wants=bluetooth.service

[Service]
Type=simple
User=pi
WorkingDirectory=/home/pi/ConsolaConfig
ExecStart=/usr/bin/python3 /home/pi/ConsolaConfig/launcher_bluetooth.py
Restart=on-failure
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
```

Guardar: `Ctrl+X`, `Y`, `Enter`

### 8.2 Habilitar servicio

```bash
# Habilitar
sudo systemctl enable wearable.service

# Iniciar
sudo systemctl start wearable.service

# Ver estado
sudo systemctl status wearable.service

# Ver logs
sudo journalctl -u wearable.service -f

# Detener
sudo systemctl stop wearable.service
```

---

## 📊 Paso 9: Monitoreo y Logs

### 9.1 Ver logs en tiempo real

```bash
# Logs del sistema Bluetooth
sudo journalctl -u bluetooth -f

# Logs del servicio wearable (si está habilitado)
sudo journalctl -u wearable.service -f

# Últimas 50 líneas
sudo journalctl -n 50

# Ver logs específicos de hoy
journalctl --since today -u wearable.service
```

### 9.2 Crear archivo de logs personalizado

```bash
# Crear carpeta de logs
mkdir -p ~/ConsolaConfig/logs

# Modificar script para guardar logs
# Agregar al inicio del script Python:
import logging

logging.basicConfig(
    filename='/home/pi/ConsolaConfig/logs/wearable.log',
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
```

### 9.3 Limpiar logs antiguos

```bash
# Ver tamaño de logs
du -sh ~/ConsolaConfig/logs/

# Limpiar logs
rm ~/ConsolaConfig/logs/*.log

# O crear script de rotación
sudo nano /etc/logrotate.d/wearable
```

---

## 🔌 Paso 10: Gestión de Bluetooth en Headless

### 10.1 Emparejar dispositivo manualmente (si es necesario)

```bash
# Iniciar bluetoothctl
bluetoothctl

# Dentro de bluetoothctl:
agent on                    # Activar agente
default-agent              # Hacer agente por defecto
power on                    # Encender Bluetooth
scan on                     # Escanear dispositivos
# Esperar a que aparezca: [NEW] Device XX:XX:XX:XX:XX:XX MPU6050_Wearable
pair XX:XX:XX:XX:XX:XX     # Emparejar
trust XX:XX:XX:XX:XX:XX    # Confiar en el dispositivo
connect XX:XX:XX:XX:XX:XX  # Conectar
quit                        # Salir
```

### 10.2 Verificar dispositivos emparejados

```bash
# Listar dispositivos emparejados
bluetoothctl paired-devices

# Debe mostrar:
# Device XX:XX:XX:XX:XX:XX MPU6050_Wearable
```

### 10.3 Solucionar problemas de Bluetooth

```bash
# Reiniciar Bluetooth
sudo systemctl restart bluetooth

# Ver estado detallado
sudo hcitool -i hci0 lescan

# Limpiar caché de Bluetooth
sudo rm -rf /var/lib/bluetooth/*/
sudo systemctl restart bluetooth
```

---

## 🖥️ Paso 11: Conexión Remota Persistente

### 11.1 Usar Screen o Tmux (para SSH persistente)

```bash
# Instalar screen
sudo apt install -y screen

# Crear sesión de screen
screen -S wearable

# Dentro de screen:
cd ~/ConsolaConfig
python3 test_bluetooth.py

# Desconectar sin cerrar (Ctrl+A, luego D)

# Volver a conectar
screen -r wearable

# Ver sesiones activas
screen -ls

# Detener sesión
screen -X -S wearable quit
```

### 11.2 Usar Tmux (alternativa más moderna)

```bash
# Instalar tmux
sudo apt install -y tmux

# Crear sesión
tmux new-session -d -s wearable

# Ejecutar comando
tmux send-keys -t wearable "cd ~/ConsolaConfig && python3 test_bluetooth.py" Enter

# Ver sesiones
tmux list-sessions

# Conectarse a sesión
tmux attach-session -t wearable

# Salir: Ctrl+B, D
```

---

## 🔐 Paso 12: Seguridad en Headless

### 12.1 Cambiar contraseña SSH

```bash
# Cambiar contraseña del usuario pi
passwd

# Cambiar contraseña de root (opcional)
sudo passwd root
```

### 12.2 Configurar SSH más seguro

```bash
sudo nano /etc/ssh/sshd_config

# Cambiar/agregar estas líneas:
Port 22                      # Puedes cambiar a otro puerto
PermitRootLogin no          # Deshabilitar login de root
PasswordAuthentication yes   # Permitir contraseña
PubkeyAuthentication yes    # Permitir claves públicas (más seguro)

# Guardar y reiniciar SSH
sudo systemctl restart ssh
```

### 12.3 Usar clave SSH (más seguro que contraseña)

```bash
# Desde tu PC (no en Raspberry Pi):
ssh-keygen -t rsa -b 4096

# Copiar clave pública a RPi
ssh-copy-id -i ~/.ssh/id_rsa.pub pi@192.168.1.XXX

# Ahora puedes conectarte sin contraseña
ssh pi@192.168.1.XXX
```

---

## 📱 Paso 13: Acceso Remoto Desde Teléfono (Opcional)

### 13.1 Instalar app SSH en teléfono

**Android:**
- JuiceSSH
- Termius
- ConnectBot

**iPhone:**
- Terminus
- Prompt 3
- SSH Files – Secure ShellFish

### 13.2 Configurar conexión

```
Host: 192.168.1.XXX
Puerto: 22
Usuario: pi
Contraseña: tu_contraseña
# O agregar la clave privada SSH
```

---

## 🐛 Paso 14: Solución de Problemas Comunes

### Problema: "No se puede conectar por SSH"

```bash
# Verificar que SSH está habilitado
sudo systemctl status ssh

# Si no está corriendo:
sudo systemctl start ssh
sudo systemctl enable ssh

# Verificar firewall
sudo iptables -L
# No debe haber restricciones al puerto 22
```

### Problema: "Bluetooth no funciona"

```bash
# Verificar hardware
rfkill list

# Si está bloqueado:
sudo rfkill unblock bluetooth

# Reiniciar Bluetooth
sudo systemctl restart bluetooth

# Ver logs de Bluetooth
sudo journalctl -u bluetooth -n 50
```

### Problema: "Script Python da error de permisos"

```bash
# Verificar permisos
ls -la ~/ConsolaConfig/

# Dar permisos
chmod +x ~/ConsolaConfig/*.py

# O ejecutar con Python explícitamente
python3 ~/ConsolaConfig/test_bluetooth.py
```

### Problema: "Conexión WiFi inestable"

```bash
# Ver conexión
iwconfig wlan0

# Reiniciar WiFi
sudo systemctl restart dhcpcd

# Reconetar manualmente
sudo wpa_cli -i wlan0 reconfigure

# Ver logs de WiFi
sudo journalctl -u wpa_supplicant -f
```

---

## 📋 Checklist Final (Headless)

- [ ] Raspberry Pi OS Lite grabado en SD
- [ ] SSH habilitado y funcionando
- [ ] Bluetooth instalado y habilitado
- [ ] PyBluez instalado correctamente
- [ ] Carpetas `/ConsolaConfig/` creadas
- [ ] Scripts Python descargados y permisos asignados
- [ ] ESP32 con código del wearable subido
- [ ] Test de Bluetooth ejecutado y funcionando
- [ ] Servicio systemd configurado (opcional)
- [ ] Logs funcionando correctamente
- [ ] Contraseña SSH cambiada
- [ ] Clave SSH configurada (opcional pero recomendado)

---

## 🚀 Comandos Útiles Rápidos

```bash
# Ver IP de la Raspberry
hostname -I

# Conectarse por SSH desde PC
ssh pi@192.168.1.XXX

# Copiar archivo desde PC a RPi
scp archivo.txt pi@192.168.1.XXX:~/

# Copiar archivo desde RPi a PC
scp pi@192.168.1.XXX:~/archivo.txt .

# Ejecutar comando remoto
ssh pi@192.168.1.XXX "comando"

# Ver procesos Python en ejecución
ps aux | grep python

# Matar proceso
kill -9 PID

# Ver uso de memoria
free -h

# Ver uso de disco
df -h

# Espacio en carpeta
du -sh ~/ConsolaConfig

# Ver temperatura del CPU
vcgencmd measure_temp

# Ver versión del SO
cat /etc/os-release
```

---

## 📚 Diferencias OS Lite vs Desktop

| Característica | OS Lite | OS Desktop |
|----------------|---------|-----------|
| **Tamaño** | ~600 MB | ~3 GB |
| **RAM requerida** | 512 MB | 2 GB+ |
| **GUI** | ❌ No | ✅ Sí |
| **SSH** | ✅ Incluido | ✅ Incluido |
| **Bluetooth CLI** | ✅ bluetoothctl | ✅ + GUI |
| **Terminal** | ✅ SSH/UART | ✅ SSH + Local |
| **Ideal para** | Servers, Headless | Desarrollo local |

---

## 🎯 Próximos Pasos

1. **Seguir los pasos 1-7** en orden
2. **Ejecutar test** y verificar funcionamiento
3. **Configurar logs** para monitoreo
4. **Automatizar con systemd** para inicio automático
5. **Optimizar Bluetooth** si hay interferencia

---

## 🆘 Soporte

Para problemas específicos de OS Lite:

1. Ver logs: `sudo journalctl -xe`
2. Verificar recursos: `top` o `htop`
3. Consultar foro: https://forums.raspberrypi.com/
4. Documentación oficial: https://www.raspberrypi.com/documentation/

---

**Documento específico para Raspberry Pi OS Lite - Sistema Headless**
