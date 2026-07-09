# Instalar Git en Raspberry Pi para Descargar y Actualizar Juegos

## Objetivo
Instalar y configurar Git en la Raspberry Pi para descargar y actualizar repositorios de juegos que se almacenarán en `/home/cerebrino/consola/` al mismo nivel que `game-launcher`.

## Estructura de Directorios

Los juegos se organizarán así:

```
/home/cerebrino/consola/
├── venv/                    # Virtualenv con dependencias
├── game-launcher/           # Launcher de la consola
├── juego1/                  # Primer juego (clonado con Git)
├── juego2/                  # Segundo juego (clonado con Git)
└── otro-juego/              # Más juegos...
```

Cada juego es un repositorio Git que se puede actualizar fácilmente.

---

## Instalación de Git

### 1. Actualizar el Sistema
```bash
sudo apt update
sudo apt upgrade -y
```

### 2. Instalar Git
```bash
sudo apt install -y git
```

### 3. Verificar Instalación
```bash
git --version
```

Debe mostrar algo como: `git version 2.39.0` (la versión puede variar)

---

## Configuración Inicial de Git

### 1. Configurar Identidad Global (Opcional pero Recomendado)
```bash
git config --global user.name "cerebrino"
git config --global user.email "cerebrino@consola.local"
```

### 2. Verificar Configuración
```bash
git config --global --list
```

Debe mostrar:
```
user.name=cerebrino
user.email=cerebrino@consola.local
```

---

## Script de Gestión de Juegos (Recomendado)

En lugar de ejecutar comandos manualmente, usa este script que maneja todo:

### 1. Crear el Script
```bash
nano /home/cerebrino/consola/manage-games.sh
```

### 2. Pegar el Contenido
```bash
#!/bin/bash

# Script para gestionar (descargar, actualizar, listar) juegos en la consola

CONSOLA_DIR="/home/cerebrino/consola"
LOG_FILE="/tmp/manage-games.log"

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Función para registrar en log
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# Función para mostrar ayuda
show_help() {
    cat << EOF
${BLUE}=== Gestor de Juegos para Consola ===${NC}

Uso: manage-games.sh <comando> [argumentos]

Comandos:
  ${GREEN}download <URL> [nombre]${NC}
    Descarga un nuevo juego desde un repositorio Git
    
    Ejemplos:
      manage-games.sh download https://github.com/usuario/juego1.git
      manage-games.sh download https://github.com/usuario/juego1.git mi-juego
    
    Si no especificas nombre, se usa el nombre del repositorio

  ${GREEN}update <nombre-juego>${NC}
    Actualiza un juego específico
    
    Ejemplo:
      manage-games.sh update juego1

  ${GREEN}update-all${NC}
    Actualiza todos los juegos (excepto game-launcher)
    
    Ejemplo:
      manage-games.sh update-all

  ${GREEN}list${NC}
    Muestra todos los juegos instalados
    
    Ejemplo:
      manage-games.sh list

  ${GREEN}status <nombre-juego>${NC}
    Muestra el estado Git de un juego específico
    
    Ejemplo:
      manage-games.sh status juego1

  ${GREEN}info <nombre-juego>${NC}
    Muestra información detallada de un juego (URL, rama, último commit)
    
    Ejemplo:
      manage-games.sh info juego1

  ${GREEN}help${NC}
    Muestra esta ayuda

EOF
}

# Función para descargar un juego
download_game() {
    local url="$1"
    local nombre="$2"
    
    # Si no se proporciona nombre, extraerlo de la URL
    if [ -z "$nombre" ]; then
        nombre=$(basename "$url" .git)
    fi
    
    local juego_path="$CONSOLA_DIR/$nombre"
    
    # Validar que la URL no esté vacía
    if [ -z "$url" ]; then
        echo -e "${RED}✗ Error: Debes proporcionar una URL${NC}"
        return 1
    fi
    
    # Validar que el juego no exista ya
    if [ -d "$juego_path" ]; then
        echo -e "${RED}✗ Error: El juego '$nombre' ya existe en $juego_path${NC}"
        return 1
    fi
    
    echo -e "${BLUE}📥 Descargando: $nombre${NC}"
    echo -e "   URL: $url"
    
    cd "$CONSOLA_DIR"
    
    if git clone "$url" "$nombre" >> "$LOG_FILE" 2>&1; then
        echo -e "${GREEN}✓ $nombre descargado correctamente${NC}"
        log "DESCARGA OK: $nombre desde $url"
        return 0
    else
        echo -e "${RED}✗ Error al descargar $nombre${NC}"
        echo -e "   Verifica la URL y que tengas acceso al repositorio"
        log "DESCARGA ERROR: $nombre desde $url"
        return 1
    fi
}

# Función para actualizar un juego específico
update_game() {
    local nombre="$1"
    local juego_path="$CONSOLA_DIR/$nombre"
    
    # Validar que existe
    if [ ! -d "$juego_path" ]; then
        echo -e "${RED}✗ Error: El juego '$nombre' no existe${NC}"
        return 1
    fi
    
    # Validar que es un repositorio Git
    if [ ! -d "$juego_path/.git" ]; then
        echo -e "${RED}✗ Error: '$nombre' no es un repositorio Git${NC}"
        return 1
    fi
    
    echo -e "${BLUE}🔄 Actualizando: $nombre${NC}"
    
    cd "$juego_path"
    
    # Obtener rama actual
    local rama=$(git rev-parse --abbrev-ref HEAD)
    
    if git pull origin "$rama" >> "$LOG_FILE" 2>&1; then
        echo -e "${GREEN}✓ $nombre actualizado correctamente${NC}"
        log "UPDATE OK: $nombre (rama: $rama)"
        return 0
    else
        echo -e "${RED}✗ Error al actualizar $nombre${NC}"
        log "UPDATE ERROR: $nombre (rama: $rama)"
        return 1
    fi
}

# Función para actualizar todos los juegos
update_all_games() {
    echo -e "${BLUE}=== Actualizando Todos los Juegos ===${NC}"
    echo ""
    
    local total=0
    local success=0
    local failed=0
    
    for juego_dir in "$CONSOLA_DIR"/*; do
        if [ -d "$juego_dir" ] && [ -d "$juego_dir/.git" ]; then
            local nombre=$(basename "$juego_dir")
            
            # Excluir directorios que no son juegos
            if [ "$nombre" == "game-launcher" ] || [ "$nombre" == "venv" ]; then
                continue
            fi
            
            total=$((total + 1))
            
            if update_game "$nombre"; then
                success=$((success + 1))
            else
                failed=$((failed + 1))
            fi
            
            echo ""
        fi
    done
    
    echo -e "${BLUE}=== Resumen ===${NC}"
    echo "Total de juegos: $total"
    echo -e "${GREEN}Actualizados exitosamente: $success${NC}"
    if [ $failed -gt 0 ]; then
        echo -e "${RED}Con errores: $failed${NC}"
    fi
}

# Función para listar juegos
list_games() {
    echo -e "${BLUE}=== Juegos Instalados ===${NC}"
    echo ""
    
    local count=0
    
    for juego_dir in "$CONSOLA_DIR"/*; do
        if [ -d "$juego_dir" ]; then
            local nombre=$(basename "$juego_dir")
            
            # Excluir directorios especiales
            if [ "$nombre" == "venv" ]; then
                continue
            fi
            
            count=$((count + 1))
            
            if [ -d "$juego_dir/.git" ]; then
                # Es un repositorio Git
                cd "$juego_dir"
                local rama=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
                local url=$(git config --get remote.origin.url 2>/dev/null)
                echo -e "${GREEN}$count. $nombre${NC}"
                echo "   Rama: $rama"
                echo "   URL: $url"
            else
                # No es repositorio Git
                echo -e "${YELLOW}$count. $nombre${NC} (no es repositorio Git)"
            fi
            
            echo ""
        fi
    done
    
    if [ $count -eq 0 ]; then
        echo -e "${YELLOW}No hay juegos instalados${NC}"
    fi
}

# Función para mostrar estado de un juego
status_game() {
    local nombre="$1"
    local juego_path="$CONSOLA_DIR/$nombre"
    
    if [ ! -d "$juego_path" ]; then
        echo -e "${RED}✗ Error: El juego '$nombre' no existe${NC}"
        return 1
    fi
    
    if [ ! -d "$juego_path/.git" ]; then
        echo -e "${RED}✗ Error: '$nombre' no es un repositorio Git${NC}"
        return 1
    fi
    
    echo -e "${BLUE}=== Estado: $nombre ===${NC}"
    echo ""
    
    cd "$juego_path"
    
    echo -e "${YELLOW}Rama actual:${NC}"
    git branch -v
    echo ""
    
    echo -e "${YELLOW}Estado del repositorio:${NC}"
    git status
    echo ""
    
    echo -e "${YELLOW}Últimos commits:${NC}"
    git log --oneline -5
}

# Función para mostrar información detallada
info_game() {
    local nombre="$1"
    local juego_path="$CONSOLA_DIR/$nombre"
    
    if [ ! -d "$juego_path" ]; then
        echo -e "${RED}✗ Error: El juego '$nombre' no existe${NC}"
        return 1
    fi
    
    if [ ! -d "$juego_path/.git" ]; then
        echo -e "${RED}✗ Error: '$nombre' no es un repositorio Git${NC}"
        return 1
    fi
    
    echo -e "${BLUE}=== Información: $nombre ===${NC}"
    echo ""
    
    cd "$juego_path"
    
    local url=$(git config --get remote.origin.url)
    local rama=$(git rev-parse --abbrev-ref HEAD)
    local ultimo_commit=$(git log -1 --format="%h - %s (%ai)")
    local cambios=$(git status --porcelain | wc -l)
    local total_commits=$(git rev-list --count HEAD)
    
    echo -e "${YELLOW}Nombre:${NC} $nombre"
    echo -e "${YELLOW}Ruta:${NC} $juego_path"
    echo -e "${YELLOW}Repositorio:${NC} $url"
    echo -e "${YELLOW}Rama:${NC} $rama"
    echo -e "${YELLOW}Total de commits:${NC} $total_commits"
    echo -e "${YELLOW}Cambios locales:${NC} $cambios"
    echo -e "${YELLOW}Último commit:${NC}"
    echo "  $ultimo_commit"
}

# Main
case "${1:-help}" in
    download)
        download_game "$2" "$3"
        ;;
    update)
        update_game "$2"
        ;;
    update-all)
        update_all_games
        ;;
    list)
        list_games
        ;;
    status)
        status_game "$2"
        ;;
    info)
        info_game "$2"
        ;;
    help|"")
        show_help
        ;;
    *)
        echo -e "${RED}Comando desconocido: $1${NC}"
        echo "Usa 'manage-games.sh help' para ver los comandos disponibles"
        exit 1
        ;;
esac
```

### 3. Hacer Ejecutable el Script
```bash
chmod +x /home/cerebrino/consola/manage-games.sh
```

---

## Uso del Script

### Descargar un Juego Nuevo

**Con nombre automático (extrae del nombre del repo):**
```bash
/home/cerebrino/consola/manage-games.sh download https://github.com/usuario/mi-juego.git
```

**Con nombre personalizado:**
```bash
/home/cerebrino/consola/manage-games.sh download https://github.com/usuario/mi-juego.git juego-especial
```

### Actualizar un Juego Específico
```bash
/home/cerebrino/consola/manage-games.sh update juego1
```

### Actualizar Todos los Juegos
```bash
/home/cerebrino/consola/manage-games.sh update-all
```

### Listar Juegos Instalados
```bash
/home/cerebrino/consola/manage-games.sh list
```

**Output ejemplo:**
```
=== Juegos Instalados ===

1. juego1
   Rama: main
   URL: https://github.com/usuario/juego1.git

2. juego2
   Rama: master
   URL: https://github.com/usuario/juego2.git

3. game-launcher
   Rama: main
   URL: https://github.com/usuario/game-launcher.git
```

### Ver Estado de un Juego
```bash
/home/cerebrino/consola/manage-games.sh status juego1
```

### Ver Información Detallada
```bash
/home/cerebrino/consola/manage-games.sh info juego1
```

### Ver Ayuda
```bash
/home/cerebrino/consola/manage-games.sh help
```

---

## Crear Alias para Facilitar Uso

Puedes crear un alias en bash para que no tengas que escribir la ruta completa:

### 1. Editar .bashrc
```bash
nano ~/.bashrc
```

### 2. Agregar al Final
```bash
alias manage-games="/home/cerebrino/consola/manage-games.sh"
```

### 3. Recargar .bashrc
```bash
source ~/.bashrc
```

### 4. Ahora Puedes Usar Directamente
```bash
manage-games help
manage-games download https://github.com/usuario/nuevo-juego.git
manage-games update juego1
manage-games update-all
manage-games list
```

---

## Integrar en el Launcher (Actualización Automática)

Si quieres que se actualicen los juegos al iniciar el launcher:

### 1. Editar ~/.xinitrc
```bash
nano ~/.xinitrc
```

### 2. Agregar Actualización Automática
```bash
#!/bin/bash

# Actualizar todos los juegos antes de iniciar el launcher
echo "Actualizando juegos..." >> /tmp/launcher.log
/home/cerebrino/consola/manage-games.sh update-all >> /tmp/launcher.log 2>&1

# Ahora iniciar el launcher
cd /home/cerebrino/consola
source venv/bin/activate
python game-launcher/main.py >> /tmp/launcher-app.log 2>&1

# Si llega aquí, la app terminó. Reinicia X
sleep 5
```

---

## Logs

El script registra todas las operaciones en `/tmp/manage-games.log`. Para verlas:

```bash
cat /tmp/manage-games.log
```

Para ver solo las últimas operaciones:
```bash
tail -20 /tmp/manage-games.log
```

---

## Descarga Manual (si no usas el script)

Si prefieres hacerlo manualmente sin el script:

### 1. Ir a la Carpeta de Consola
```bash
cd /home/cerebrino/consola
```

### 2. Clonar un Repositorio
```bash
git clone https://github.com/usuario/mi-juego.git nombre-del-juego
```

### 3. Actualizar Después
```bash
cd nombre-del-juego
git pull origin main
```

---

## Autenticación con SSH (Repositorios Privados)

Si los repositorios son privados, necesitas configurar SSH:

### 1. Generar Clave SSH
```bash
ssh-keygen -t ed25519 -C "cerebrino@consola.local"
```

Presiona Enter en todas las preguntas.

### 2. Ver la Clave Pública
```bash
cat ~/.ssh/id_ed25519.pub
```

### 3. Agregar a GitHub (o tu Proveedor)
- Ve a tu perfil → Settings → SSH and GPG keys
- New SSH key → Pega el contenido
- Save

### 4. Descargar con SSH
```bash
manage-games.sh download git@github.com:usuario/mi-juego.git
```

### 5. Verificar Conexión SSH
```bash
ssh -T git@github.com
```

---

## Solución de Problemas

### "Git no encontrado"
```bash
sudo apt install -y git
```

### Error de Autenticación
```bash
fatal: Authentication failed
```

**Soluciones:**
1. Verifica credenciales
2. Usa SSH en lugar de HTTPS
3. Crea un Personal Access Token en GitHub

### Conflictos al Actualizar
```bash
CONFLICT (add/add): Merge conflict in archivo.txt
```

**Solución:**
```bash
cd /home/cerebrino/consola/nombre-juego
git checkout --ours .  # Mantener tu versión
git add .
git commit -m "Resuelto conflicto"
```

### El Script No Funciona
Verifica permisos:
```bash
ls -la /home/cerebrino/consola/manage-games.sh
chmod +x /home/cerebrino/consola/manage-games.sh
```

---

## Estructura Recomendada de un Juego

```
mi-juego/
├── main.py              # Punto de entrada
├── requirements.txt     # Dependencias (opcional)
├── assets/              # Imágenes, sonidos
├── src/                 # Código fuente
├── .gitignore           # Archivos a ignorar
└── README.md            # Documentación
```

---

## Próximos Pasos

1. ✅ Instala Git
2. ✅ Copia el script `manage-games.sh`
3. 🎮 Descarga tu primer juego con: `manage-games.sh download <URL>`
4. 🔄 Prueba las actualizaciones: `manage-games.sh update juego1`
5. 📋 Configura SSH si necesitas repositorios privados
6. ⚙️ Integra con el launcher si quieres actualizaciones automáticas

---

## Referencias

- [Documentación Oficial de Git](https://git-scm.com/doc)
- [GitHub Guides](https://guides.github.com/)
- [Comandos Git Útiles](https://git-scm.com/book/en/v2)
