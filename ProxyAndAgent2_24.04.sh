#!/bin/bash
# GWS NOC - Zabbix Proxy + Agent 2 / Ubuntu 24.04 LTS
# Version 1.1.0 - candidato de laboratorio, instalacion nueva.
# Conserva los banners ASCII originales y muestra el avance por etapas.
# No redimensiona discos, no instala Java Gateway y no elimina este script.
# Dimensionamiento informativo: las desviaciones no bloquean la instalacion.
set +x
set -Eeuo pipefail
umask 077
export LC_ALL=C
export MYSQL_HISTFILE=/dev/null
VERSION=1.1.0
SERVER1=zabbix01.nubecentral.com
SERVER2=zabbix02.nubecentral.com
DB_NAME=zabbix_proxy
DB_USER=zabbix
MON_USER=zbx_monitor
PSK_FILE=/opt/encrypted.key
FLAG=/var/tmp/mi_script_ejecutado.flag
CACHE=128M
HISTORY=128M
HISTORY_INDEX=32M
BUFFER_POOL=1024M
REDO=512M
AGENT_CONF=/etc/zabbix/zabbix_agent2.conf
PROXY_CONF=/etc/zabbix/zabbix_proxy.conf
MYSQL_CONF=/etc/mysql/mysql.conf.d/99-gws-zabbix.cnf
SESSION_CONF=/etc/zabbix/zabbix_agent2.d/plugins.d/99-gws-mysql.conf

# Banners ASCII recuperados del instalador original.
BannerGWS() {
  echo "

                                                                   ..........
                                                            ...::----------::..
                                                          ..:------------------:..
                                                        ..:-----:::......::------:.
                                                        ..--::...          ..:------:::..
                                                         ....            ..:------------:..
                                                                         .:-:....  ....:--:
                      .........         ....                       ...    ... .............
                  .-+*########**=.    .=*#*=                      -*##+.    .=**#######**.
                .=*#####****######*:  .-*###.                    .*###=.  .=######**#####:
              .-*###*:..    ...=###+.  .+###=         ...        =###*:  .=###*...  .....
             .-###*-..          ....   .-*###:      .*##*:      .*###=.  .+###-
            .:###*-.                    .+###+     .+####*.     =###*.   .+####+:.
            .=###=.                      :*###:   .=######+.   :*###-     .=#########+:.
            .=###=.        .-======-.     +###+   -*##**##*=   =*##+        .:*##########*:
            .=###=.       .-#######*=     .*##*-.:+###:.###*:.:*###:            ...-+*#####+.
            .:*##*-.       .:---+##*=      =###+.=###-. :###+:=###+                   .:*###=
             .-####-..          +##*=      .*##*+###=.  .=###**##*.         ..         .=###+
              .-*###*-...  ....+###*=       -######+:    .+######-.       .=**:...   ..-###*-
                .=*######***######*-.        +####*-.    .:*####*..       -*#####****#####*-.
                  .:+**#######**=.           :*##*=.      .:*##*-.         .-+*########**-.
                      .........               ....          ....              ..........

            .:... ..... ........ :.....:....:.. ......    ..... .....      .:..::::::..:::::.
            .:... ....:  .:.::.. :.. .......:.. ......    ...:.  .:.     .:::.:..:.  .:......
            ..    .....  ......  :..........:.. ......    .....   .      ::...:....  ..:::::.
                                                                         .::::.


  "
}

function BannerZabbixAgent2() {
  echo "
 #######    ##     ######   ######    ####    ##  ##              ##       ####   #######  ##   ##  ######    ####
 #   ##    ####     ##  ##   ##  ##    ##     ##  ##             ####     ##  ##   ##   #  ###  ##  # ## #   ##  ##
    ##    ##  ##    ##  ##   ##  ##    ##      ####             ##  ##   ##        ## #    #### ##    ##         ##
   ##     ##  ##    #####    #####     ##       ##     ######   ##  ##   ##        ####    ## ####    ##       ###
  ##      ######    ##  ##   ##  ##    ##      ####             ######   ##  ###   ## #    ##  ###    ##      ##
 ##    #  ##  ##    ##  ##   ##  ##    ##     ##  ##            ##  ##    ##  ##   ##   #  ##   ##    ##     ##  ##
 #######  ##  ##   ######   ######    ####    ##  ##            ##  ##     #####  #######  ##   ##   ####    ######

  "

}

function BannerMysql() {
  echo "

 ##   ##  ##  ##    #####   #####   ####               #####   #######  ######   ##   ##  #######  ######
 ### ###  ##  ##   ##   ## ##   ##   ##               ##   ##   ##   #   ##  ##  ##   ##   ##   #   ##  ##
 #######  ##  ##   #       ##   ##   ##               #         ## #     ##  ##   ## ##    ## #     ##  ##
 #######   ####     #####  ##   ##   ##                #####    ####     #####    ## ##    ####     #####
 ## # ##    ##          ## ##   ##   ##   #                ##   ## #     ## ##     ###     ## #     ## ##
 ##   ##    ##     ##   ## ##  ###   ##  ##           ##   ##   ##   #   ##  ##    ###     ##   #   ##  ##
 ##   ##   ####     #####   #####   #######            #####   #######  #### ##     #     #######  #### ##
                               ###

"
}

function BannerZabbixproxy() {
  echo "
 #######    ##     ######   ######    ####    ##  ##            ######   ######    #####   ##  ##   ##  ##
 #   ##    ####     ##  ##   ##  ##    ##     ##  ##             ##  ##   ##  ##  ##   ##  ##  ##   ##  ##
    ##    ##  ##    ##  ##   ##  ##    ##      ####              ##  ##   ##  ##  ##   ##   ####    ##  ##
   ##     ##  ##    #####    #####     ##       ##     ######    #####    #####   ##   ##    ##      ####
  ##      ######    ##  ##   ##  ##    ##      ####              ##       ## ##   ##   ##   ####      ##
 ##    #  ##  ##    ##  ##   ##  ##    ##     ##  ##             ##       ##  ##  ##   ##  ##  ##     ##
 #######  ##  ##   ######   ######    ####    ##  ##            ####     #### ##   #####   ##  ##    ####


  "

}

BannerConfZabbixProxy() {
  echo "

    ####    #####   ##   ##  #######                    ######   ######    #####   ##  ##   ##  ##            #######    ##     ######   ######    ####    ##  ##
  ##  ##  ##   ##  ###  ##   ##   #                     ##  ##   ##  ##  ##   ##  ##  ##   ##  ##            #   ##    ####     ##  ##   ##  ##    ##     ##  ##
 ##       ##   ##  #### ##   ## #                       ##  ##   ##  ##  ##   ##   ####    ##  ##               ##    ##  ##    ##  ##   ##  ##    ##      ####
 ##       ##   ##  ## ####   ####                       #####    #####   ##   ##    ##      ####               ##     ##  ##    #####    #####     ##       ##
 ##       ##   ##  ##  ###   ## #                       ##       ## ##   ##   ##   ####      ##               ##      ######    ##  ##   ##  ##    ##      ####
  ##  ##  ##   ##  ##   ##   ##        ##               ##       ##  ##  ##   ##  ##  ##     ##              ##    #  ##  ##    ##  ##   ##  ##    ##     ##  ##
   ####    #####   ##   ##  ####       ##              ####     #### ##   #####   ##  ##    ####             #######  ##  ##   ######   ######    ####    ##  ##



  "
}

# PRESENTACION: colores solo en terminal; sin limpiar la pantalla ni ocultar APT.
# El porcentaje representa etapas completadas, no tiempo transcurrido.
STEP=0
COMPLETED=0
LOG=
WORK=
BACKUP=
REPORT=
TOTAL=12
LABELS=(
  'Validacion de permisos y sistema operativo'
  'Inventario y validacion de recursos'
  'Dependencias y conectividad TCP 10051'
  'Numero de oportunidad y credenciales'
  'Instalacion de Zabbix Agent 2'
  'Instalacion de MySQL Server'
  'Instalacion de Zabbix Proxy'
  'Optimizacion MySQL y esquema del Proxy'
  'Configuracion Agent 2 y monitoreo MySQL'
  'Configuracion Proxy, hostname y PSK'
  'Inicio y validacion de servicios y metricas'
  'Reporte final de instalacion'
)
BANNERS=( '' '' '' '' BannerZabbixAgent2 BannerMysql BannerZabbixproxy '' '' BannerConfZabbixProxy '' '' )
C_OK= C_WARN= C_ERR= C_INFO= C_RESET=
if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb ]]; then
  C_OK=$'\e[1;32m'; C_WARN=$'\e[1;33m'; C_ERR=$'\e[1;31m'; C_INFO=$'\e[1;36m'; C_RESET=$'\e[0m'
fi
status() {
  local kind=$1 color= message
  shift
  message=$*
  case "$kind" in
    OK) color=$C_OK;; WARNING) color=$C_WARN;; ERROR) color=$C_ERR;; *) color=$C_INFO;;
  esac
  printf '%s[%s]%s %s\n' "$color" "$kind" "$C_RESET" "$message"
  if [[ -n $LOG ]]; then printf '%s [%s] %s\n' "$(date +'%F %T')" "$kind" "$message" >> "$LOG"; fi
}
log() { status INFO "$*"; }
warn() { status WARNING "$*"; }
die() { status ERROR "Etapa $STEP/$TOTAL: $*" >&2; exit 1; }
progress_bar() {
  local done=$1 n bar='' i
  n=$((done * 20 / TOTAL))
  for ((i=0; i<20; i++)); do
    if ((i<n)); then bar+='#'; else bar+='-'; fi
  done
  printf '%s[%s]%s %02d/%02d etapas completadas (%d%%)\n' "$C_INFO" "$bar" "$C_RESET" "$done" "$TOTAL" "$((done*100/TOTAL))"
}
stage_begin() {
  STEP=$1
  local banner=${BANNERS[STEP-1]}
  if [[ -n $banner ]]; then "$banner"; fi
  printf '\n%s\n' '========================================================================'
  status INFO "$(printf '[%02d/%02d] %s' "$STEP" "$TOTAL" "${LABELS[STEP-1]}")"
  progress_bar "$COMPLETED"
  printf '%s\n' '------------------------------------------------------------------------'
}
stage_done() {
  COMPLETED=$STEP
  status OK "$(printf '[%02d/%02d] %s - completada' "$STEP" "$TOTAL" "${LABELS[STEP-1]}")"
  progress_bar "$COMPLETED"
}
run_stage() {
  stage_begin "$1"
  "$2"
  stage_done
}
cleanup() {
  local rc=$?
  if [[ -n $WORK ]]; then rm -rf -- "$WORK"; fi
  unset DB_PASSWORD MON_PASSWORD
  if ((rc != 0)); then
    printf '\n%s[ERROR]%s Instalacion interrumpida. Etapas completadas: %d/%d.\n' "$C_ERR" "$C_RESET" "$COMPLETED" "$TOTAL" >&2
    if [[ -n $BACKUP ]]; then printf 'Evidencia local: %s\n' "$BACKUP" >&2; fi
  fi
}
# El preview solo utiliza funciones de presentacion. No instala ni pide secretos.
preview_progress() {
  BannerGWS
  printf '\nMODO DEMOSTRACION - sin cambios, sin instalacion ni credenciales.\n'
  local i
  for ((i=1; i<=TOTAL; i++)); do
    stage_begin "$i"
    status INFO 'SIMULADO: operacion de esta etapa.'
    stage_done
  done
  printf '\nFin de la demostracion. No se ha instalado ningun componente.\n'
}

backup_file() { if [[ -e $1 ]]; then cp -a --parents "$1" "$BACKUP"; fi; }
# Establece una sola ocurrencia activa de cada parametro. No pasa secretos por argv.
set_conf() {
  local file=$1 key=$2 value=$3 tmp
  tmp=$(mktemp "$WORK/conf.XXXXXX")
  awk -v k="$key" '$0 !~ "^[[:space:]]*#?[[:space:]]*" k "[[:space:]]*="' "$file" > "$tmp"
  printf '%s=%s\n' "$key" "$value" >> "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
}
# Contraseñas sin espacios en extremos ni caracteres de control (formato Zabbix).
ask_password() {
  local label=$1 var=$2 p q
  while :; do
    read -r -s -p "$label: " p; echo
    read -r -s -p 'Confirmar: ' q; echo
    if [[ $p == "$q" && ${#p} -ge 12 && $p != [[:space:]]* && $p != *[[:space:]] && ! $p =~ [[:cntrl:]] ]]; then
      printf -v "$var" '%s' "$p"; return
    fi
    echo 'No coinciden o no cumplen longitud minima de 12 y formato.'
  done
}
# SQL: NO_BACKSLASH_ESCAPES y duplicacion de comillas simples.
sql_literal() { local v=$1; v=${v//\'/\'\'}; printf "'%s'" "$v"; }
# Archivo temporal protegido para cliente MySQL; se elimina al salir.
client_cnf() {
  local file=$1 user=$2 pw=$3
  pw=${pw//\\/\\\\}; pw=${pw//\"/\\\"}
  printf '[client]\nuser=%s\npassword="%s"\nprotocol=socket\n' "$user" "$pw" > "$file"
  chmod 600 "$file"
}
admin() { mysql --no-defaults --protocol=socket -uroot "$@"; }
check_service() { systemctl is-active --quiet "$1" || die "Servicio $1 no activo"; }
# Recursos: RAM utilizable (8 GiB nominales suelen verse como algo menos).
resource_inventory() {
  CPU=$(nproc)
  RAM_KIB=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
  ROOT_SRC=$(findmnt -n -o SOURCE /)
  DB_PATH=/var/lib/mysql
  [[ -d $DB_PATH ]] || DB_PATH=/var/lib
  DB_SRC=$(findmnt -n -o SOURCE -T "$DB_PATH")
  ROOT_DISK=$(lsblk -sbn -o TYPE,SIZE "${ROOT_SRC%%\[*}" 2>/dev/null | awk '$1=="disk" && $2>m {m=$2} END {print m+0}' || true)
  DB_DISK=$(lsblk -sbn -o TYPE,SIZE "${DB_SRC%%\[*}" 2>/dev/null | awk '$1=="disk" && $2>m {m=$2} END {print m+0}' || true)
  ROOT_DISK=${ROOT_DISK:-0}; DB_DISK=${DB_DISK:-0}
  DB_FREE=$(df -B1 --output=avail "$DB_PATH" | tail -1 | tr -d ' ')
  DB_FS_SIZE=$(df -B1 --output=size "$DB_PATH" | tail -1 | tr -d ' ')
  collect_resource_observations
}

# Perfil recomendado, no requisito bloqueante. Recalcular al inicio y al final.
# MemTotal es RAM utilizable: 7 GiB es la tolerancia del perfil nominal de 8 GiB.
collect_resource_observations() {
  RESOURCE_OBSERVATIONS=()
  if (( CPU < 4 )); then
    RESOURCE_OBSERVATIONS+=("CPU: $CPU vCPU disponibles; ampliar a 4 vCPU como minimo.")
  fi
  if (( RAM_KIB < 7*1024*1024 )); then
    RESOURCE_OBSERVATIONS+=("RAM: $RAM_KIB KiB utilizables; ampliar la VM a 8 GiB nominales como minimo.")
  fi
  if (( RAM_KIB < 4*1024*1024 )); then
    RESOURCE_OBSERVATIONS+=("RAM critica: inferior a 4 GiB utilizables. Riesgo de OOM o saturacion con el perfil MySQL de 1024M. Redimensionar antes de produccion.")
  fi
  if (( DB_DISK == 0 )); then
    RESOURCE_OBSERVATIONS+=("Disco: no se pudo determinar el disco que respalda MySQL; verificar manualmente el objetivo de 100 GB.")
  elif (( DB_DISK < 100000000000 )); then
    RESOURCE_OBSERVATIONS+=("Disco MySQL: $DB_DISK bytes; ampliar a 100 GB como minimo.")
  fi
  if (( DB_FS_SIZE < 90000000000 )); then
    RESOURCE_OBSERVATIONS+=("Filesystem MySQL: $DB_FS_SIZE bytes; revisar capacidad asignada a la particion, LVM o filesystem dedicado. Referencia: 90 GB.")
  fi
  if (( DB_FREE < 10*1024*1024*1024 )); then
    RESOURCE_OBSERVATIONS+=("Espacio libre MySQL: $DB_FREE bytes; inferior a 10 GiB. Riesgo de falta de espacio durante la instalacion u operacion.")
  fi
  RESOURCE_OK=1
  if (( ${#RESOURCE_OBSERVATIONS[@]} > 0 )); then RESOURCE_OK=0; fi
}

print_resource_summary() {
  local observation
  printf '\n%s\n' '--- OBSERVACIONES DE DIMENSIONAMIENTO ---'
  if (( RESOURCE_OK )); then
    echo 'Perfil de recursos: CUMPLE los umbrales de referencia.'
  else
    echo 'Perfil de recursos: NO CUMPLE - REDIMENSIONAMIENTO / REVISION PENDIENTE.'
    for observation in "${RESOURCE_OBSERVATIONS[@]}"; do
      printf '[WARNING] %s\n' "$observation"
    done
    echo 'Accion cliente: revisar las observaciones y redimensionar antes de habilitar produccion.'
    echo 'El instalador no modifica discos, particiones ni volumenes LVM.'
  fi
}

check_root_os() {
  [[ $EUID -eq 0 ]] || { die 'Ejecute como root (sudo bash script.sh).'; }
  [[ -t 0 && -t 1 ]] || { die 'Se requiere terminal interactiva.'; }
  exec 9>/run/lock/gws-proxy-install.lock
  flock -n 9 || { die 'Ya existe otra instalacion en curso.'; }
  [[ ! -e $FLAG && ! -L $FLAG ]] || { die 'Instalacion previamente marcada. No es un script de actualizacion.'; }
  source /etc/os-release
  [[ ${ID:-} == ubuntu && ${VERSION_ID:-} == 24.04 ]] || { die 'Requiere Ubuntu 24.04 LTS.'; }
  # Evitar cambios sobre un proxy que ya esta instalado (usar procedimiento de upgrade).
  if dpkg-query -W -f='${Status}' zabbix-proxy-mysql 2>/dev/null | grep -q 'install ok installed'; then
    die 'Ya existe Zabbix Proxy MySQL. Use un procedimiento de actualizacion, no este instalador.'
  fi
  WORK=$(mktemp -d /run/gws-proxy.XXXXXX)
  BACKUP=$(mktemp -d /root/gws-proxy-v1.1.0-XXXXXXXX)
  LOG=$BACKUP/install.log
  REPORT=$BACKUP/report.txt
  log "Ubuntu $VERSION_ID validado; instalador $VERSION. Evidencia local: $BACKUP"
}

check_resources() {
  resource_inventory
  log "Comprobando perfil 4 vCPU / 8 GiB RAM nominal / 100 GB disco"
  printf 'CPU: %s vCPU | RAM utilizable: %s KiB | Disco fisico BD: %s bytes\n' "$CPU" "$RAM_KIB" "$DB_DISK"
  lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
  df -hT / "$DB_PATH"
  # Las desviaciones se notifican, sin cancelar ni solicitar confirmacion LAB.
  # Los fallos reales de APT, MySQL, Zabbix y sus validaciones siguen siendo bloqueantes.
  local observation
  if (( ! RESOURCE_OK )); then
    for observation in "${RESOURCE_OBSERVATIONS[@]}"; do warn "$observation"; done
    warn 'Se continuara la instalacion. Las observaciones se repetiran en el reporte final.'
  else
    status OK 'Perfil de recursos dentro de los umbrales de referencia.'
  fi
}

check_connectivity() {
  # Conserva zona horaria, destinos HA e identidad PSK del original.
  timedatectl set-timezone America/La_Paz
  log "Actualizando catalogo APT (salida visible)..."
  apt-get update
  log "Instalando dependencias de conectividad..."
  apt-get install -y ca-certificates wget netcat-openbsd openssl
  CONNECTED_SERVER=
  for server in "$SERVER1" "$SERVER2"; do
    log "Probando $server:10051..."
    if nc -z -w 5 "$server" 10051; then CONNECTED_SERVER=$server; break; else warn "Sin conectividad con $server:10051"; fi
  done
  [[ -n $CONNECTED_SERVER ]] || die 'Sin conectividad TCP 10051 hacia Zabbix Server.'
  log "Conectividad TCP validada con $CONNECTED_SERVER"
}

request_credentials() {
  read -r -p 'Numero de oportunidad/contrato (hostname): ' HOST
  [[ $HOST =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ && ${#HOST} -le 63 && $HOST != *..* && $HOST != *.-* && $HOST != *-.* ]] || die 'Hostname invalido.'
  ask_password 'Password de la BD zabbix_proxy (usuario zabbix)' DB_PASSWORD
  ask_password 'Password de monitoreo MySQL (zbx_monitor)' MON_PASSWORD
  [[ $DB_PASSWORD != "$MON_PASSWORD" ]] || die 'Use contrasenas diferentes.'
  client_cnf "$WORK/db.cnf" "$DB_USER" "$DB_PASSWORD"
  client_cnf "$WORK/mon.cnf" "$MON_USER" "$MON_PASSWORD"
}

Install_zabbix_agent() {
  log "Descargando repositorio oficial de Zabbix 6.0..."
  wget --timeout=30 -O "$WORK/zabbix-release.deb" 'https://repo.zabbix.com/zabbix/6.0/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_6.0+ubuntu24.04_all.deb'
  dpkg -i "$WORK/zabbix-release.deb"
  apt-get update
  # Resolver versiones de la rama 6.0 antes de instalar (no migrar a otra rama).
  declare -gA PKGS=()
  for pkg in zabbix-agent2 zabbix-proxy-mysql zabbix-sql-scripts; do
    candidate=$(apt-cache policy "$pkg" | awk '/Candidate:/ {print $2; exit}')
    [[ $candidate =~ ^([0-9]+:)?6\.0\. ]] || die "Candidato no pertenece a Zabbix 6.0: $pkg"
    PKGS[$pkg]="$pkg=$candidate"
    log "Version candidata: $pkg $candidate"
  done
  log 'Instalando Zabbix Agent 2 (salida APT visible)...'
  apt-get install -y "${PKGS[zabbix-agent2]}"
  # Detener hasta configurar; no se declara operativo todavia.
  systemctl stop zabbix-agent2
  log 'Paquete Agent 2 instalado; configuracion y arranque pendientes.'
}

Install_mysql() {
  log 'Instalando MySQL Server (salida APT visible)...'
  apt-get install -y mysql-server
  systemctl enable --now mysql
  check_service mysql
  admin -Nse 'SELECT 1' >/dev/null || die 'Se requiere acceso administrativo local MySQL por socket.'
  MYSQL_VERSION=$(admin -Nse 'SELECT VERSION()')
  [[ $MYSQL_VERSION == 8.0.* ]] || die "MySQL 8.0 requerido: $MYSQL_VERSION"
  admin -Nse "SHOW GLOBAL VARIABLES LIKE 'innodb_redo_log_capacity'" | grep -q innodb_redo_log_capacity || die 'MySQL no soporta innodb_redo_log_capacity.'
  log "MySQL activo; version $MYSQL_VERSION"
}

Install_Zabbix_Proxy() {
  log 'Instalando Zabbix Proxy MySQL y esquema SQL (salida APT visible)...'
  apt-get install -y "${PKGS[zabbix-proxy-mysql]}" "${PKGS[zabbix-sql-scripts]}"
  systemctl stop zabbix-proxy
  log 'Paquete Proxy instalado; configuracion y arranque pendientes.'
}

ZabbixBD() {
  log "Aplicando Buffer Pool $BUFFER_POOL y Redo Log $REDO..."
  backup_file "$MYSQL_CONF"
  admin -e "SHOW GLOBAL VARIABLES WHERE Variable_name IN ('innodb_buffer_pool_size','innodb_redo_log_capacity');" >> "$LOG"
  cat > "$MYSQL_CONF" <<EOF
[mysqld]
innodb_buffer_pool_size=$BUFFER_POOL
innodb_redo_log_capacity=$REDO
EOF
  chmod 644 "$MYSQL_CONF"
  restore_mysql_conf() {
    if [[ -f $BACKUP$MYSQL_CONF ]]; then cp -a "$BACKUP$MYSQL_CONF" "$MYSQL_CONF"; else rm -f "$MYSQL_CONF"; fi
  }
  if ! mysqld --validate-config --user=mysql >> "$LOG" 2>&1; then
    restore_mysql_conf; die 'Configuracion MySQL invalida; archivo restaurado.'
  fi
  if ! systemctl restart mysql || ! systemctl is-active --quiet mysql; then
    restore_mysql_conf; systemctl restart mysql || true; die 'MySQL no inicio; se intento restaurar configuracion.'
  fi
  if ! actual_pool=$(admin -Nse 'SELECT @@GLOBAL.innodb_buffer_pool_size') || ! actual_redo=$(admin -Nse 'SELECT @@GLOBAL.innodb_redo_log_capacity') || [[ $actual_pool != 1073741824 || $actual_redo != 536870912 ]]; then
    restore_mysql_conf; systemctl restart mysql || true; die 'MySQL no aplica los valores solicitados; revise configuracion concurrente.'
  fi
  log "Valores MySQL efectivos validados: $actual_pool / $actual_redo bytes"
  # No cambia credenciales de cuentas existentes ni borra datos.
  for user in "$DB_USER" "$MON_USER"; do
    log "Verificando o creando cuenta local $user..."
    if [[ $(admin -Nse "SELECT COUNT(*) FROM mysql.user WHERE User='$user' AND Host='localhost'") != 0 ]]; then
      cnf=$WORK/db.cnf; [[ $user == "$MON_USER" ]] && cnf=$WORK/mon.cnf
      mysql --defaults-file="$cnf" -Nse 'SELECT 1' >/dev/null 2>&1 || die "Cuenta $user existente con credencial distinta. No se cambia."
    else
      pw=$DB_PASSWORD; [[ $user == "$MON_USER" ]] && pw=$MON_PASSWORD
      { printf "SET SESSION sql_mode='NO_BACKSLASH_ESCAPES';\nCREATE USER '%s'@'localhost' IDENTIFIED BY " "$user"; sql_literal "$pw"; printf ';\n'; } | admin >/dev/null 2> "$WORK/sql.err" || die "No se pudo crear la cuenta $user (revise politica de passwords)."
      unset pw
    fi
  done
  admin <<'SQL'
CREATE DATABASE IF NOT EXISTS zabbix_proxy CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
GRANT ALL PRIVILEGES ON zabbix_proxy.* TO 'zabbix'@'localhost';
GRANT USAGE, REPLICATION CLIENT, PROCESS, SHOW DATABASES, SHOW VIEW ON *.* TO 'zbx_monitor'@'localhost';
SQL
  admin -e "SHOW GRANTS FOR 'zbx_monitor'@'localhost';" | tee -a "$LOG"
  mysql --defaults-file="$WORK/db.cnf" "$DB_NAME" -Nse 'SELECT 1' >/dev/null || die 'No se pudo validar acceso de zabbix a la BD.'
  mysql --defaults-file="$WORK/mon.cnf" -e "SHOW GLOBAL STATUS LIKE 'Uptime';" || die 'No se pudo validar acceso de zbx_monitor.'
  count=$(admin -Nse "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='zabbix_proxy'")
  if [[ $count == 0 ]]; then
    log "Importando esquema SQL del Proxy; puede tardar..."
    [[ -r /usr/share/zabbix-sql-scripts/mysql/proxy.sql ]] || die 'No se encuentra proxy.sql'
    # Activar temporalmente la opcion requerida por Zabbix para importar con binlog.
    trust_before=$(admin -Nse 'SELECT @@GLOBAL.log_bin_trust_function_creators')
    [[ $trust_before == 0 || $trust_before == 1 ]] || die 'No se pudo leer log_bin_trust_function_creators.'
    admin -e 'SET GLOBAL log_bin_trust_function_creators=1'
    import_rc=0
    mysql --defaults-file="$WORK/db.cnf" --default-character-set=utf8mb4 "$DB_NAME" < /usr/share/zabbix-sql-scripts/mysql/proxy.sql || import_rc=$?
    admin -e "SET GLOBAL log_bin_trust_function_creators=$trust_before"
    (( import_rc == 0 )) || die 'Importacion de esquema incompleta. No reintentar sin revisar la BD.' 
  else
    log 'BD no vacia: no se sobrescribira el esquema.'
  fi
  mysql --defaults-file="$WORK/db.cnf" "$DB_NAME" -Nse 'SELECT mandatory,optional FROM dbversion' || die 'Esquema de proxy no valido.'
  mysql --defaults-file="$WORK/db.cnf" "$DB_NAME" -Nse 'SELECT COUNT(*) FROM hosts' >/dev/null
}

Config_agent_mysql() {
  backup_file "$AGENT_CONF"; backup_file "$SESSION_CONF"
  log "Configurando Agent 2 y sesion local GWSMySQL (sin mostrar credenciales)..."
  # Agent local pasivo: se admite loopback y la IP local, como en el instalador original.
  IP=$(ip -4 route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
  [[ -n $IP ]] || die 'No se pudo identificar IP local.'
  set_conf "$AGENT_CONF" Server "127.0.0.1,$IP"
  set_conf "$AGENT_CONF" Hostname "$HOST"
  sed -i -E '/^[[:space:]]*ServerActive[[:space:]]*=/s/^/#/' "$AGENT_CONF"
  # Sesion MySQL local: credencial no viaja en los item keys ni macros.
  # Usar socket local detectado en MySQL, sin necesidad de acceso TCP a la BD.
  # El archivo conserva la contrasena en texto local protegido; no incluir en tickets.
  SOCKET=$(admin -Nse 'SELECT @@socket')
  [[ $SOCKET == /* && -S $SOCKET ]] || die 'Socket MySQL no encontrado.'
  install -d -m 755 /etc/zabbix/zabbix_agent2.d/plugins.d
  if ! grep -Eq '^[[:space:]]*Include[[:space:]]*=[[:space:]]*/etc/zabbix/zabbix_agent2.d/plugins.d/\*\.conf[[:space:]]*$' "$AGENT_CONF"; then
    printf '\nInclude=/etc/zabbix/zabbix_agent2.d/plugins.d/*.conf\n' >> "$AGENT_CONF"
  fi
  {
    printf 'Plugins.Mysql.Sessions.GWSMySQL.Uri=unix:%s\n' "$SOCKET"
    printf 'Plugins.Mysql.Sessions.GWSMySQL.User=%s\n' "$MON_USER"
    printf 'Plugins.Mysql.Sessions.GWSMySQL.Password=%s\n' "$MON_PASSWORD"
  } > "$SESSION_CONF"
  chown root:zabbix "$SESSION_CONF"; chmod 640 "$SESSION_CONF"
  log "Sesion local configurada; validacion de metricas pendiente."
}

Config_zabbix_proxy() {
  backup_file "$PROXY_CONF"; backup_file "$PSK_FILE"
  backup_file /etc/hostname
  hostnamectl set-hostname "$HOST"
  [[ $(hostnamectl --static) == "$HOST" ]] || die 'Hostname no aplicado.'
  # No sustituir una PSK preexistente.
  if [[ ! -e $PSK_FILE && ! -L $PSK_FILE ]]; then
    log "Generando PSK en $PSK_FILE (sin registrar su valor)..."
    openssl rand -hex 32 > "$PSK_FILE"
  else
    log "PSK existente: se conserva si es valida."
  fi
  [[ -f $PSK_FILE && ! -L $PSK_FILE ]] || die 'Archivo PSK no regular.'
  grep -Eq '^[A-Fa-f0-9]{64}$' "$PSK_FILE" && [[ $(wc -l < "$PSK_FILE") == 1 ]] || die 'PSK no valida (64 hex).'
  chown root:zabbix "$PSK_FILE"; chmod 640 "$PSK_FILE"
  log "Aplicando cache $CACHE, history $HISTORY e index $HISTORY_INDEX..."
  set_conf "$PROXY_CONF" ProxyMode 0
  set_conf "$PROXY_CONF" Server "$SERVER1;$SERVER2"
  set_conf "$PROXY_CONF" Hostname "$HOST"
  set_conf "$PROXY_CONF" DBName "$DB_NAME"
  set_conf "$PROXY_CONF" DBUser "$DB_USER"
  set_conf "$PROXY_CONF" DBPassword "$DB_PASSWORD"
  set_conf "$PROXY_CONF" TLSConnect psk
  set_conf "$PROXY_CONF" TLSAccept psk
  set_conf "$PROXY_CONF" TLSPSKIdentity "$HOST"
  set_conf "$PROXY_CONF" TLSPSKFile "$PSK_FILE"
  set_conf "$PROXY_CONF" CacheSize "$CACHE"
  set_conf "$PROXY_CONF" HistoryCacheSize "$HISTORY"
  set_conf "$PROXY_CONF" HistoryIndexCacheSize "$HISTORY_INDEX"
  chown root:zabbix "$PROXY_CONF"; chmod 640 "$PROXY_CONF"
}

validate_services() {
  systemctl enable zabbix-agent2 zabbix-proxy
  log "Iniciando Agent 2..."
  systemctl restart zabbix-agent2
  check_service zabbix-agent2
  # Ejecutar como zabbix para validar permisos y las claves del template oficial.
  # Las macros USER y PASSWORD deben quedar vacias en el frontend.
  if ! runuser -u zabbix -- zabbix_agent2 -c "$AGENT_CONF" -t 'mysql.ping["GWSMySQL","",""]' > "$WORK/ping.out" 2>&1; then die 'Fallo en prueba mysql.ping del agente.'; fi
  grep -Eq '\[[a-zA-Z0-9]+\|1\][[:space:]]*$' "$WORK/ping.out" || die 'mysql.ping no devuelve 1.'
  log 'mysql.ping[GWSMySQL]: PASS (1)'
  if ! runuser -u zabbix -- zabbix_agent2 -c "$AGENT_CONF" -t 'mysql.get_status_variables["GWSMySQL","",""]' > "$WORK/status.out" 2>&1; then die 'Fallo en consulta de metricas MySQL.'; fi
  grep -Eq '"Uptime"[[:space:]]*:' "$WORK/status.out" || die 'mysql.get_status_variables no devuelve Uptime.'
  log 'mysql.get_status_variables[GWSMySQL]: PASS (Uptime presente)'
  log "Iniciando Zabbix Proxy..."
  systemctl restart zabbix-proxy
  sleep 3
  for svc in mysql zabbix-agent2 zabbix-proxy; do
    check_service "$svc"
    systemctl is-enabled --quiet "$svc" || die "Servicio $svc no habilitado"
    status OK "Servicio $svc activo y habilitado."
  done
  # Recarga es auxiliar, no prueba de comunicacion con el servidor remoto.
  if zabbix_proxy -c "$PROXY_CONF" -R config_cache_reload >> "$LOG" 2>&1; then log 'Solicitud de recarga de cache enviada.'; else warn 'Recarga auxiliar no realizada.'; fi
}

final_report() {
  resource_inventory
  {
    echo '================ GWS NOC - REPORTE FINAL ================'
    printf 'Version instalador: %s\nFecha: %s\nHostname / ProxyName / PSK identity: %s\nIPv4: %s\n' "$VERSION" "$(date -Is)" "$HOST" "$IP"
    printf 'SO: %s\nCPU disponibles: %s vCPU (objetivo 4)\n' "$PRETTY_NAME" "$CPU"
    lscpu | grep -E '^(Model name|CPU\(s\)):' || true
    echo 'RAM (objetivo 8 GiB nominal):'; free -h
    printf 'Disco fisico mayor que respalda /: %s bytes\nDisco fisico mayor que respalda MySQL: %s bytes (objetivo >=100 GB decimales)\n' "$ROOT_DISK" "$DB_DISK"
    echo '--- Discos, particiones y filesystem ---'; lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
    df -hT / /var/lib/mysql
    if command -v pvs >/dev/null; then echo '--- LVM (solo lectura) ---'; pvs || true; vgs || true; lvs || true; fi
    echo '--- Versiones ---'; dpkg-query -W -f='${Package} ${Version}\n' zabbix-proxy-mysql zabbix-agent2 mysql-server
    echo '--- Servicios ---'; for svc in mysql zabbix-proxy zabbix-agent2; do printf '%s: %s / %s\n' "$svc" "$(systemctl is-active "$svc")" "$(systemctl is-enabled "$svc")"; done
    echo '--- Zabbix Proxy ---'; grep -E '^(ProxyMode|Server|Hostname|CacheSize|HistoryCacheSize|HistoryIndexCacheSize|TLSConnect|TLSPSKIdentity|TLSPSKFile)=' "$PROXY_CONF"
    echo '--- MySQL (valores efectivos en bytes) ---'; admin -e "SHOW GLOBAL VARIABLES WHERE Variable_name IN ('innodb_buffer_pool_size','innodb_redo_log_capacity');"
    echo '--- Permisos de monitoreo ---'; admin -e "SHOW GRANTS FOR 'zbx_monitor'@'localhost';"
    echo 'mysql.ping[GWSMySQL]: 1 (PASS local)'
    echo 'mysql.get_status_variables[GWSMySQL]: PASS (Uptime presente)'
    echo 'Macros del template MySQL by Zabbix agent 2: DSN=GWSMySQL; USER y PASSWORD vacias.'
    printf 'PSK: archivo %s, permisos %s (valor excluido del informe)\n' "$PSK_FILE" "$(stat -c '%a %U:%G' "$PSK_FILE")"
    echo 'Pendiente en frontend: registrar proxy activo/PSK, asignar host al proxy, asociar template MySQL y validar Latest data.'
    echo 'No se modificaron discos/particiones/LVM. No se instalo Java Gateway.'
    print_resource_summary
    echo '========================================================'
  } | tee "$REPORT"
  # Marca unicamente tras verificaciones locales. No certifica registro en frontend.
  ( set -o noclobber; printf '%s %s\n' "$VERSION" "$(date -Is)" > "$FLAG" )
  log "Instalacion local completada. Reporte: $REPORT. Respaldos: $BACKUP"
}

# Punto de entrada. El orden de las funciones refleja el avance en pantalla.
if [[ ${1:-} == --preview-progress && $# == 1 ]]; then
  preview_progress
  exit 0
fi
if (( $# != 0 )); then printf 'Uso: %s [--preview-progress]\n' "$0" >&2; exit 2; fi
trap cleanup EXIT
trap 'rc=$?; status ERROR "Fallo inesperado: etapa $STEP/$TOTAL, linea $LINENO, codigo $rc." >&2; exit "$rc"' ERR
trap 'die "Instalacion interrumpida por senal."' INT TERM
BannerGWS
printf '\nGWS NOC | Instalador v%s | Ubuntu 24.04 LTS\n' "$VERSION"
run_stage 1 check_root_os
run_stage 2 check_resources
run_stage 3 check_connectivity
run_stage 4 request_credentials
run_stage 5 Install_zabbix_agent
run_stage 6 Install_mysql
run_stage 7 Install_Zabbix_Proxy
run_stage 8 ZabbixBD
run_stage 9 Config_agent_mysql
run_stage 10 Config_zabbix_proxy
run_stage 11 validate_services
run_stage 12 final_report
if (( RESOURCE_OK )); then
  status OK 'Instalacion LOCAL completada; registro y metricas remotas pendientes en Zabbix Server.'
else
  status OK 'Instalacion LOCAL completada CON OBSERVACIONES de dimensionamiento.'
  warn 'NO habilitar produccion hasta revisar los recursos. Registro y metricas remotas pendientes.'
  log "Consulte las observaciones en $REPORT"
fi
# La PSK se entrega exclusivamente en la terminal, nunca en el log/reporte.
printf '\nPSK para registrar el proxy (NO copiar a GitHub ni tickets):\n' > /dev/tty
cat "$PSK_FILE" > /dev/tty
printf '\n' > /dev/tty
