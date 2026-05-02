#!/bin/bash
# ============================================================
# scripts/ops2.sh — Internal Link State Checker
# Proyecto: jose-practica-4
# Autor: Jose Angel Aponte | github.com/Angelus6935
#
# Verifica el estado de enlaces internos:
#   HA inter-router (HSRP links) por sitio
#   LAN gateways — routers hacia switches core
#
# Uso: bash ~/netauto/scripts/ops2.sh  |  alias: ops2
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$(dirname "$SCRIPT_DIR")/lib"
LOG_DIR="$(dirname "$SCRIPT_DIR")/logs"

source "$LIB_DIR/colors.sh"
source "$LIB_DIR/devices.sh"

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
LOGFILE="$LOG_DIR/ops2_$(date '+%Y%m%d_%H%M%S').log"
TOTAL=0
LINKS_OK=0
LINKS_FAIL=0
SSH_TIMEOUT=8

# ------------------------------------------------------------
# ENLACES HA — Inter-router por sitio
# Formato: "NOMBRE|ROUTER_SSH_IP|IP_DESTINO|INTF_LOCAL|INTF_REMOTA|SITIO"
# ------------------------------------------------------------
HA_LINKS=(
    "BA-R1↔BA-R2|192.168.249.10|10.2.0.2|e1/0.30|e1/0.30|Buenos Aires"
    "BHA-R1↔BHA-R2|192.168.249.20|10.2.1.2|e1/0.30|e1/0.30|Bahia Blanca"
    "NQ-R1↔NQ-R2|192.168.249.30|10.2.2.2|e1/0.30|e1/0.30|Neuquen"
)

# ------------------------------------------------------------
# ENLACES LAN — Router hacia Switch Core (ping delegado)
# Formato: "NOMBRE|ROUTER_SSH_IP|IP_SW|SITIO"
# ------------------------------------------------------------
LAN_LINKS=(
    "BA-R1→BA-SW-CORE|192.168.249.10|192.168.100.12|Buenos Aires"
    "BHA-R1→BHA-SW-CORE|192.168.249.20|192.168.100.22|Bahia Blanca"
    "NQ-R1→NQ-SW-CORE|192.168.249.30|192.168.100.32|Neuquen"
    "NQSUB-R1→NQSUB-SW-ACC|192.168.249.40|192.168.100.41|NQ-SUB"
)

# ------------------------------------------------------------
# HSRP STATUS — verificar quién es Active/Standby
# ------------------------------------------------------------
HSRP_CHECKS=(
    "Buenos Aires|192.168.249.10|192.168.249.11"
    "Bahia Blanca|192.168.249.20|192.168.249.21"
    "Neuquen|192.168.249.30|192.168.249.31"
)

# ------------------------------------------------------------
# FUNCIONES
# ------------------------------------------------------------
log() { echo -e "$1" | tee -a "$LOGFILE"; }

ping_via_router() {
    local router_ip="$1"
    local target_ip="$2"
    local result

    result=$(sshpass -p "$LAB1_PASS" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
        -o HostKeyAlgorithms=+ssh-rsa \
        "$LAB1_USER@$router_ip" \
        "ping $target_ip repeat 3 timeout 2" 2>/dev/null)

    if echo "$result" | grep -qi "!!!"; then
        echo "OK"
    elif echo "$result" | grep -qi "success rate is [1-9]"; then
        echo "DEGRADED"
    else
        echo "FAIL"
    fi
}

check_ha_link() {
    local entry="$1"
    local nombre=$(echo "$entry"      | cut -d'|' -f1)
    local router_ip=$(echo "$entry"   | cut -d'|' -f2)
    local target_ip=$(echo "$entry"   | cut -d'|' -f3)
    local intf_local=$(echo "$entry"  | cut -d'|' -f4)
    local intf_remota=$(echo "$entry" | cut -d'|' -f5)
    local sitio=$(echo "$entry"       | cut -d'|' -f6)

    TOTAL=$((TOTAL + 1))
    local estado
    estado=$(ping_via_router "$router_ip" "$target_ip")

    case "$estado" in
        OK)
            log "  $OK  $nombre  ${GRAY}[HA — $sitio]${RESET}"
            log "       ${GRAY}$intf_local ←→ $intf_remota | Enlace HA operativo${RESET}"
            LINKS_OK=$((LINKS_OK + 1))
            ;;
        DEGRADED)
            log "  $WARN $nombre  ${YELLOW}[HA — $sitio]${RESET}"
            log "       ${YELLOW}⚠ $intf_local ←→ $intf_remota | Pérdida de paquetes${RESET}"
            LINKS_FAIL=$((LINKS_FAIL + 1))
            ;;
        FAIL)
            log "  $FAIL $nombre  ${RED}[HA — $sitio]${RESET}"
            log "       ${RED}✖ $intf_local ←→ $intf_remota | Enlace HA CAIDO${RESET}"
            LINKS_FAIL=$((LINKS_FAIL + 1))
            ;;
    esac
    echo ""
}

check_lan_link() {
    local entry="$1"
    local nombre=$(echo "$entry"    | cut -d'|' -f1)
    local router_ip=$(echo "$entry" | cut -d'|' -f2)
    local sw_ip=$(echo "$entry"     | cut -d'|' -f3)
    local sitio=$(echo "$entry"     | cut -d'|' -f4)

    TOTAL=$((TOTAL + 1))
    local estado
    estado=$(ping_via_router "$router_ip" "$sw_ip")

    case "$estado" in
        OK)
            log "  $OK  $nombre  ${GRAY}[LAN — $sitio]${RESET}"
            log "       ${GRAY}Router → $sw_ip | Acceso LAN operativo${RESET}"
            LINKS_OK=$((LINKS_OK + 1))
            ;;
        DEGRADED)
            log "  $WARN $nombre  ${YELLOW}[LAN — $sitio]${RESET}"
            log "       ${YELLOW}⚠ Router → $sw_ip | Pérdida de paquetes${RESET}"
            LINKS_FAIL=$((LINKS_FAIL + 1))
            ;;
        FAIL)
            log "  $FAIL $nombre  ${RED}[LAN — $sitio]${RESET}"
            log "       ${RED}✖ Router → $sw_ip | Switch INACCESIBLE${RESET}"
            LINKS_FAIL=$((LINKS_FAIL + 1))
            ;;
    esac
    echo ""
}

check_hsrp() {
    local entry="$1"
    local sitio=$(echo "$entry"  | cut -d'|' -f1)
    local r1_ip=$(echo "$entry"  | cut -d'|' -f2)
    local r2_ip=$(echo "$entry"  | cut -d'|' -f3)

    local r1_status r2_status
    r1_status=$(sshpass -p "$LAB1_PASS" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
        -o HostKeyAlgorithms=+ssh-rsa \
        "$LAB1_USER@$r1_ip" \
        "show standby brief | include Ethernet0/0" 2>/dev/null | awk '{print $5}')

    r2_status=$(sshpass -p "$LAB1_PASS" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
        -o HostKeyAlgorithms=+ssh-rsa \
        "$LAB1_USER@$r2_ip" \
        "show standby brief | include Ethernet0/0" 2>/dev/null | awk '{print $5}')

    [ -z "$r1_status" ] && r1_status="N/A"
    [ -z "$r2_status" ] && r2_status="N/A"

    if echo "$r1_status $r2_status" | grep -qi "Active\|Standby"; then
        log "  $OK  HSRP $sitio"
        log "       ${GRAY}R1: ${GREEN}$r1_status${RESET}${GRAY} | R2: ${CYAN}$r2_status${RESET}"
    else
        log "  $WARN HSRP $sitio"
        log "       ${YELLOW}⚠ R1: $r1_status | R2: $r2_status — verificar manualmente${RESET}"
    fi
    echo ""
}

print_summary() {
    separator
    log "  ${BOLD}RESUMEN OPS2 — INTERNOS | $TIMESTAMP${RESET}"
    separator
    log "  Total enlaces : $TOTAL"
    log "  ${GREEN}OK            : $LINKS_OK${RESET}"
    log "  ${RED}Con falla     : $LINKS_FAIL${RESET}"
    separator
    log "  Log guardado  : $LOGFILE"
    echo ""
    if [ "$LINKS_FAIL" -eq 0 ]; then
        log "  ${GREEN}${BOLD}✔ TODOS LOS ENLACES INTERNOS OPERATIVOS${RESET}"
    else
        log "  ${RED}${BOLD}✖ $LINKS_FAIL ENLACE(S) CON FALLA — REVISAR INMEDIATAMENTE${RESET}"
    fi
    echo ""
}

# ------------------------------------------------------------
# MAIN
# ------------------------------------------------------------
clear
echo ""
section "OPS2 — INTERNAL LINK STATE CHECKER | jose-practica-4"
log "  ${INFO} Inicio : $TIMESTAMP"
log "  ${INFO} Log    : $LOGFILE"

mkdir -p "$LOG_DIR"

section "ENLACES HA — Inter-router HSRP"
log "  ${BOLD}${YELLOW}[ ESTADO HSRP POR SITIO ]${RESET}\n"
for entry in "${HSRP_CHECKS[@]}"; do
    check_hsrp "$entry"
done

log "  ${BOLD}${YELLOW}[ CONECTIVIDAD HA LINKS ]${RESET}\n"
for entry in "${HA_LINKS[@]}"; do
    check_ha_link "$entry"
done

section "ENLACES LAN — Router hacia Switch Core"
log "  ${BOLD}${YELLOW}[ LAN GATEWAYS ]${RESET}\n"
for entry in "${LAN_LINKS[@]}"; do
    check_lan_link "$entry"
done

print_summary
