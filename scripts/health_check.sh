#!/bin/bash
# ============================================================
# scripts/health_check.sh — Verificación de salud de los labs
# Proyecto: jose-practica-4
# Autor: Jose Angel Aponte | github.com/Angelus6935
#
# Checks realizados:
#   1. Ping directo desde Jump Server a routers/FortiGate/MikroTik
#   2. SSH a routers directos (practica-1)
#   3. Ping delegado a switches — el router hace el ping internamente
#   4. SSH a switches via router jump_host (practica-1)
#   5. SSH a FortiGate y MikroTik (practica-2)
#
# Uso: bash ~/netauto/scripts/health_check.sh
#      bash ~/netauto/scripts/health_check.sh --lab1
#      bash ~/netauto/scripts/health_check.sh --lab2
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$(dirname "$SCRIPT_DIR")/lib"
LOG_DIR="$(dirname "$SCRIPT_DIR")/logs"

source "$LIB_DIR/colors.sh"
source "$LIB_DIR/devices.sh"

# ------------------------------------------------------------
# VARIABLES GLOBALES
# ------------------------------------------------------------
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
LOGFILE="$LOG_DIR/health_$(date '+%Y%m%d_%H%M%S').log"
TOTAL=0
PASSED=0
FAILED=0
SSH_TIMEOUT=8
PING_COUNT=2

# ------------------------------------------------------------
# FUNCIONES
# ------------------------------------------------------------

log() {
    echo -e "$1" | tee -a "$LOGFILE"
}

# Ping check — desde el Jump Server (este script corre en el JS)
check_ping() {
    local hostname="$1"
    local ip="$2"
    TOTAL=$((TOTAL + 1))

    if ping -c $PING_COUNT -W 2 "$ip" &>/dev/null; then
        log "  $OK  PING  $hostname ($ip)"
        PASSED=$((PASSED + 1))
        return 0
    else
        log "  $FAIL PING  $hostname ($ip)"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

# Ping delegado — el router hace ping al switch internamente
# Jump Server → SSH → Router → ping → Switch
check_ping_via_router() {
    local hostname="$1"
    local ip="$2"
    local jump_ip="$3"
    local user="$4"
    local pass="$5"
    TOTAL=$((TOTAL + 1))

    local result
    result=$(sshpass -p "$pass" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
        -o HostKeyAlgorithms=+ssh-rsa \
        "$user@$jump_ip" "ping $ip repeat 2 timeout 2" 2>/dev/null)

    if echo "$result" | grep -qi "success\|!!"; then
        log "  $OK  PING  $hostname ($ip) via $jump_ip"
        PASSED=$((PASSED + 1))
        return 0
    else
        log "  $FAIL PING  $hostname ($ip) via $jump_ip"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

# SSH check directo — router Cisco
check_ssh_router() {
    local hostname="$1"
    local ip="$2"
    local user="$3"
    local pass="$4"
    TOTAL=$((TOTAL + 1))

    local result
    result=$(sshpass -p "$pass" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
        -o HostKeyAlgorithms=+ssh-rsa \
        "$user@$ip" "show version | include IOS" 2>/dev/null)

    if echo "$result" | grep -qi "IOS\|Version"; then
        log "  $OK  SSH   $hostname ($ip) — IOS detectado"
        PASSED=$((PASSED + 1))
        return 0
    else
        log "  $FAIL SSH   $hostname ($ip)"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

# SSH check via jump_host — switch Cisco
check_ssh_switch() {
    local hostname="$1"
    local ip="$2"
    local jump_ip="$3"
    local user="$4"
    local pass="$5"
    TOTAL=$((TOTAL + 1))

    # SSH al router, desde ahí SSH al switch
    local result
    result=$(sshpass -p "$pass" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
        -o HostKeyAlgorithms=+ssh-rsa \
        "$user@$jump_ip" \
        "sshpass -p $pass ssh -o StrictHostKeyChecking=no \
         -o ConnectTimeout=5 \
         -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha1 \
         -o HostKeyAlgorithms=+ssh-rsa \
         $user@$ip 'show version | include IOS' 2>/dev/null" 2>/dev/null)

    if echo "$result" | grep -qi "IOS\|Version"; then
        log "  $OK  SSH   $hostname ($ip) via $jump_ip"
        PASSED=$((PASSED + 1))
        return 0
    else
        log "  $FAIL SSH   $hostname ($ip) via $jump_ip"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

# SSH check FortiGate
check_ssh_fortigate() {
    local hostname="$1"
    local ip="$2"
    TOTAL=$((TOTAL + 1))

    local result
    result=$(sshpass -p "$FG_PASS" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        "$FG_USER@$ip" "get system status | grep Version" 2>/dev/null)

    if echo "$result" | grep -qi "FortiGate\|Version"; then
        log "  $OK  SSH   $hostname ($ip) — FortiOS detectado"
        PASSED=$((PASSED + 1))
        return 0
    else
        log "  $FAIL SSH   $hostname ($ip)"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

# SSH check MikroTik
check_ssh_mikrotik() {
    local hostname="$1"
    local ip="$2"
    TOTAL=$((TOTAL + 1))

    local result
    result=$(sshpass -p "$MK_PASS" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        "$MK_USER@$ip" "/system identity print" 2>/dev/null)

    if echo "$result" | grep -qi "name\|INTERNET"; then
        log "  $OK  SSH   $hostname ($ip) — MikroTik detectado"
        PASSED=$((PASSED + 1))
        return 0
    else
        log "  $FAIL SSH   $hostname ($ip)"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

# Resumen final
print_summary() {
    echo ""
    separator
    log "  ${BOLD}RESUMEN HEALTH CHECK — $TIMESTAMP${RESET}"
    separator
    log "  Total checks : $TOTAL"
    log "  ${GREEN}Passed       : $PASSED${RESET}"
    log "  ${RED}Failed       : $FAILED${RESET}"
    separator
    log "  Log guardado : $LOGFILE"
    echo ""

    if [ "$FAILED" -eq 0 ]; then
        log "  ${GREEN}${BOLD}✔ TODOS LOS DISPOSITIVOS OPERATIVOS${RESET}"
    else
        log "  ${YELLOW}${BOLD}⚠ $FAILED dispositivo(s) con falla — revisar log${RESET}"
    fi
    echo ""
}

# ------------------------------------------------------------
# BLOQUE LAB1 — EVE-NG / Cisco
# ------------------------------------------------------------
run_lab1() {
    section "LAB 1 — jose-practica-1 | EVE-NG / Cisco IOL"

    log "\n  ${BOLD}${YELLOW}[ ROUTERS — acceso directo ]${RESET}"
    for entry in "${LAB1_ROUTERS[@]}"; do
        hostname=$(get_field "$entry" 1)
        ip=$(get_field "$entry" 2)
        check_ping "$hostname" "$ip"
        check_ssh_router "$hostname" "$ip" "$LAB1_USER" "$LAB1_PASS"
    done

    log "\n  ${BOLD}${YELLOW}[ SWITCHES — ping delegado + SSH via router ]${RESET}"
    for entry in "${LAB1_SWITCHES[@]}"; do
        hostname=$(get_field "$entry" 1)
        ip=$(get_field "$entry" 2)
        jump=$(get_field "$entry" 5)
        check_ping_via_router "$hostname" "$ip" "$jump" "$LAB1_USER" "$LAB1_PASS"
        check_ssh_switch "$hostname" "$ip" "$jump" "$LAB1_USER" "$LAB1_PASS"
    done
}

# ------------------------------------------------------------
# BLOQUE LAB2 — GNS3 / FortiGate + MikroTik
# ------------------------------------------------------------
run_lab2() {
    section "LAB 2 — jose-practica-2 | GNS3 / FortiGate + MikroTik"

    for entry in "${LAB2_DEVICES[@]}"; do
        hostname=$(get_field "$entry" 1)
        ip=$(get_field "$entry" 2)
        tipo=$(get_field "$entry" 4)

        check_ping "$hostname" "$ip"

        case "$tipo" in
            fortigate) check_ssh_fortigate "$hostname" "$ip" ;;
            mikrotik)  check_ssh_mikrotik  "$hostname" "$ip" ;;
        esac
    done
}

# ------------------------------------------------------------
# MAIN
# ------------------------------------------------------------
clear
echo ""
section "NETWORK HEALTH CHECK — jose-practica-4"
log "  ${INFO} Inicio : $TIMESTAMP"
log "  ${INFO} Log    : $LOGFILE"

mkdir -p "$LOG_DIR"

case "${1:-}" in
    --lab1) run_lab1 ;;
    --lab2) run_lab2 ;;
    *)      run_lab1; run_lab2 ;;
esac

print_summary
