#!/bin/bash
# ============================================================
# scripts/ops-diff.sh — Comparador de estados OPS
# Proyecto: jose-practica-4
# Autor: Jose Angel Aponte | github.com/Angelus6935
#
# Compara los 2 últimos logs de ops1 y ops2 y reporta:
#   - Alertas nuevas  (aparecieron)
#   - Alertas resueltas (se fueron)
#
# Uso: bash ~/netauto/scripts/ops-diff.sh
#      alias: opsdiff
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$(dirname "$SCRIPT_DIR")/lib"
LOG_DIR="$(dirname "$SCRIPT_DIR")/logs"

source "$LIB_DIR/colors.sh"

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
TOTAL_CAMBIOS=0

# ------------------------------------------------------------
# FUNCIONES
# ------------------------------------------------------------
log() { echo -e "$1"; }

# Extrae alertas de un log — busca líneas con FAIL o WARN
extract_alerts() {
    local logfile="$1"
    grep -E "FAIL|WARN" "$logfile" 2>/dev/null \
        | grep -v "Con falla\|Total\|REVISAR\|ALERTAS\|SIN ALERTAS" \
        | sed 's/\x1b\[[0-9;]*m//g' \
        | sed 's/^ *//' \
        | sort
}

# Compara dos logs y muestra diferencias
compare_logs() {
    local tipo="$1"
    local log_anterior="$2"
    local log_actual="$3"
    local cambios=0

    if [ -z "$log_anterior" ] || [ -z "$log_actual" ]; then
        log "  ${WARN} $tipo — No hay suficientes logs para comparar (necesitás al menos 2 ejecuciones)"
        echo ""
        return
    fi

    local alerts_anterior alerts_actual
    alerts_anterior=$(extract_alerts "$log_anterior")
    alerts_actual=$(extract_alerts "$log_actual")

    # Alertas nuevas — están en actual pero no en anterior
    local nuevas
    nuevas=$(comm -13 <(echo "$alerts_anterior") <(echo "$alerts_actual") 2>/dev/null)

    # Alertas resueltas — estaban en anterior pero no en actual
    local resueltas
    resueltas=$(comm -23 <(echo "$alerts_anterior") <(echo "$alerts_actual") 2>/dev/null)

    separator
    log "  ${BOLD}${CYAN}$tipo${RESET}"
    log "  ${GRAY}Anterior : $(basename "$log_anterior")${RESET}"
    log "  ${GRAY}Actual   : $(basename "$log_actual")${RESET}"
    separator

    if [ -z "$nuevas" ] && [ -z "$resueltas" ]; then
        log "  ${GREEN}✔ Sin cambios${RESET}"
    else
        if [ -n "$nuevas" ]; then
            log "\n  ${RED}${BOLD}🔴 NUEVA(S) FALLA:${RESET}"
            while IFS= read -r line; do
                [ -n "$line" ] && log "    ${RED}▸ $line${RESET}"
                cambios=$((cambios + 1))
                TOTAL_CAMBIOS=$((TOTAL_CAMBIOS + 1))
            done <<< "$nuevas"
        fi

        if [ -n "$resueltas" ]; then
            log "\n  ${GREEN}${BOLD}🟢 RECUPERADO(S):${RESET}"
            while IFS= read -r line; do
                [ -n "$line" ] && log "    ${GREEN}▸ $line${RESET}"
                cambios=$((cambios + 1))
                TOTAL_CAMBIOS=$((TOTAL_CAMBIOS + 1))
            done <<< "$resueltas"
        fi
    fi
    echo ""
}

# ------------------------------------------------------------
# MAIN
# ------------------------------------------------------------
clear
echo ""
separator
log "  ${BOLD}OPS DIFF — Comparador de estados | $TIMESTAMP${RESET}"
separator
echo ""

# Obtener los 2 últimos logs de ops1
OPS1_LOGS=($(ls -t "$LOG_DIR"/ops1_*.log 2>/dev/null | head -2))
OPS1_ACTUAL="${OPS1_LOGS[0]}"
OPS1_ANTERIOR="${OPS1_LOGS[1]}"

# Obtener los 2 últimos logs de ops2
OPS2_LOGS=($(ls -t "$LOG_DIR"/ops2_*.log 2>/dev/null | head -2))
OPS2_ACTUAL="${OPS2_LOGS[0]}"
OPS2_ANTERIOR="${OPS2_LOGS[1]}"

# Comparar
compare_logs "BGP — ops1" "$OPS1_ANTERIOR" "$OPS1_ACTUAL"
compare_logs "INTERNOS — ops2" "$OPS2_ANTERIOR" "$OPS2_ACTUAL"

# Resumen final
separator
log "  ${BOLD}RESUMEN DIFF — $TIMESTAMP${RESET}"
separator
if [ "$TOTAL_CAMBIOS" -eq 0 ]; then
    log "  ${GREEN}${BOLD}✔ Sin cambios entre las últimas dos ejecuciones${RESET}"
else
    log "  ${YELLOW}${BOLD}⚠ $TOTAL_CAMBIOS cambio(s) detectado(s)${RESET}"
fi
separator
echo ""
