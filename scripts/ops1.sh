#!/bin/bash
# ============================================================
# scripts/ops1.sh — BGP Link State Checker
# Proyecto: jose-practica-4
# Autor: Jose Angel Aponte | github.com/Angelus6935
#
# Verifica el estado de todos los enlaces BGP:
#   eBGP: BA↔BHA, BA↔NQ, BHA↔NQ (via R1 y R2)
#   iBGP: NQ-R1↔NQSUB-R1, NQ-R2↔NQSUB-R1
#
# Uso: bash ~/netauto/scripts/ops1.sh  |  alias: ops1
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$(dirname "$SCRIPT_DIR")/lib"
LOG_DIR="$(dirname "$SCRIPT_DIR")/logs"

source "$LIB_DIR/colors.sh"
source "$LIB_DIR/devices.sh"

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
LOGFILE="$LOG_DIR/ops1_$(date '+%Y%m%d_%H%M%S').log"
TOTAL=0
LINKS_OK=0
LINKS_FAIL=0
SSH_TIMEOUT=8

# ------------------------------------------------------------
# ENLACES BGP
# Formato: "NOMBRE|ROUTER_SSH_IP|IP_DESTINO|INTF_LOCAL|INTF_REMOTA|TIPO_BGP|DESCRIPCION"
# ------------------------------------------------------------
BGP_LINKS=(
    # ── eBGP AS65001 ↔ AS65002 — Buenos Aires ↔ Bahia Blanca ─
    "BA-R1↔BHA-R1|192.168.249.10|10.1.0.2|e0/1.10|e0/1.10|eBGP 65001↔65002|WAN BA-BHA via R1"
    "BA-R2↔BHA-R2|192.168.249.11|10.1.0.6|e0/1.10|e0/1.10|eBGP 65001↔65002|WAN BA-BHA via R2"

    # ── eBGP AS65001 ↔ AS65003 — Buenos Aires ↔ Neuquen ───────
    "BA-R1↔NQ-R1|192.168.249.10|10.1.1.2|e0/2.20|e0/2.20|eBGP 65001↔65003|WAN BA-NQ via R1"
    "BA-R2↔NQ-R2|192.168.249.11|10.1.1.6|e0/2.20|e0/2.20|eBGP 65001↔65003|WAN BA-NQ via R2"

    # ── eBGP AS65002 ↔ AS65003 — Bahia Blanca ↔ Neuquen ───────
    "BHA-R1↔NQ-R1|192.168.249.20|10.1.2.2|e0/2.20|e0/1.20|eBGP 65002↔65003|WAN BHA-NQ via R1"
    "BHA-R2↔NQ-R2|192.168.249.21|10.1.2.6|e0/2.20|e0/1.20|eBGP 65002↔65003|WAN BHA-NQ via R2"

    # ── iBGP AS65003 — Neuquen ↔ NQ-SUB ───────────────────────
    "NQ-R1↔NQSUB-R1|192.168.249.30|10.1.3.2|e1/1.40|e0/1.40|iBGP 65003|WAN NQ-NQSUB via R1"
    "NQ-R2↔NQSUB-R1|192.168.249.31|10.1.3.6|e1/1.40|e0/2.40|iBGP 65003|WAN NQ-NQSUB via R2"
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

# Verifica además el estado del peer BGP (ESTABLISHED o no)
check_bgp_peer() {
    local router_ip="$1"
    local peer_ip="$2"
    local result

    result=$(sshpass -p "$LAB1_PASS" ssh -o StrictHostKeyChecking=no \
        -o ConnectTimeout=$SSH_TIMEOUT \
        -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
        -o HostKeyAlgorithms=+ssh-rsa \
        "$LAB1_USER@$router_ip" \
        "show bgp summary | include $peer_ip" 2>/dev/null)

    if echo "$result" | grep -qi "Establ"; then
        echo "ESTABLISHED"
    else
        echo "DOWN"
    fi
}

check_link() {
    local entry="$1"
    local nombre=$(echo "$entry"      | cut -d'|' -f1)
    local router_ip=$(echo "$entry"   | cut -d'|' -f2)
    local target_ip=$(echo "$entry"   | cut -d'|' -f3)
    local intf_local=$(echo "$entry"  | cut -d'|' -f4)
    local intf_remota=$(echo "$entry" | cut -d'|' -f5)
    local tipo_bgp=$(echo "$entry"    | cut -d'|' -f6)
    local descripcion=$(echo "$entry" | cut -d'|' -f7)

    TOTAL=$((TOTAL + 1))

    local ping_estado bgp_estado
    ping_estado=$(ping_via_router "$router_ip" "$target_ip")
    bgp_estado=$(check_bgp_peer "$router_ip" "$target_ip")

    # Determinar estado final
    if [ "$ping_estado" = "OK" ] && [ "$bgp_estado" = "ESTABLISHED" ]; then
        log "  $OK  $nombre  ${GRAY}[$tipo_bgp]${RESET}"
        log "       ${GRAY}$intf_local ←→ $intf_remota | BGP: ${GREEN}ESTABLISHED${RESET}${GRAY} | $descripcion${RESET}"
        LINKS_OK=$((LINKS_OK + 1))

    elif [ "$ping_estado" = "DEGRADED" ] || [ "$bgp_estado" = "DOWN" ]; then
        log "  $WARN $nombre  ${YELLOW}[$tipo_bgp]${RESET}"
        log "       ${YELLOW}⚠ $intf_local ←→ $intf_remota${RESET}"
        log "       ${YELLOW}⚠ Ping: $ping_estado | BGP: $bgp_estado | $descripcion${RESET}"
        LINKS_FAIL=$((LINKS_FAIL + 1))

    else
        log "  $FAIL $nombre  ${RED}[$tipo_bgp]${RESET}"
        log "       ${RED}✖ $intf_local ←→ $intf_remota${RESET}"
        log "       ${RED}✖ Ping: $ping_estado | BGP: $bgp_estado | $descripcion${RESET}"
        LINKS_FAIL=$((LINKS_FAIL + 1))
    fi
    echo ""
}

print_summary() {
    separator
    log "  ${BOLD}RESUMEN OPS1 — BGP | $TIMESTAMP${RESET}"
    separator
    log "  Total enlaces BGP : $TOTAL"
    log "  ${GREEN}OK (ESTABLISHED)  : $LINKS_OK${RESET}"
    log "  ${RED}Con falla         : $LINKS_FAIL${RESET}"
    separator
    log "  Log guardado : $LOGFILE"
    echo ""
    if [ "$LINKS_FAIL" -eq 0 ]; then
        log "  ${GREEN}${BOLD}✔ TODOS LOS PEERS BGP ESTABLISHED${RESET}"
    else
        log "  ${RED}${BOLD}✖ $LINKS_FAIL PEER(S) BGP CON FALLA — REVISAR INMEDIATAMENTE${RESET}"
    fi
    echo ""
}

# ------------------------------------------------------------
# MAIN
# ------------------------------------------------------------
clear
echo ""
section "OPS1 — BGP LINK STATE CHECKER | jose-practica-4"
log "  ${INFO} Inicio : $TIMESTAMP"
log "  ${INFO} Log    : $LOGFILE"
log "  ${INFO} Peers  : ${#BGP_LINKS[@]} peers BGP a verificar"

mkdir -p "$LOG_DIR"

echo ""
log "  ${BOLD}${YELLOW}[ eBGP — Inter-AS ]${RESET}\n"
for entry in "${BGP_LINKS[@]:0:6}"; do
    check_link "$entry"
done

log "  ${BOLD}${YELLOW}[ iBGP — Intra-AS 65003 ]${RESET}\n"
for entry in "${BGP_LINKS[@]:6}"; do
    check_link "$entry"
done

print_summary
