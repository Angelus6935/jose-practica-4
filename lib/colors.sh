#!/bin/bash
# ============================================================
# lib/colors.sh — Librería de colores ANSI
# Proyecto: jose-practica-4
# Autor: Jose Angel Aponte | github.com/Angelus6935
# Uso: source ~/netauto/lib/colors.sh
# ============================================================

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'

# Estilos
BOLD='\033[1m'
RESET='\033[0m'

# Símbolos listos para usar
OK="${GREEN}[  OK  ]${RESET}"
FAIL="${RED}[ FAIL ]${RESET}"
WARN="${YELLOW}[ WARN ]${RESET}"
INFO="${CYAN}[ INFO ]${RESET}"
SKIP="${WHITE}[ SKIP ]${RESET}"

# Función: línea separadora
separator() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
}

# Función: header de sección
section() {
    echo ""
    separator
    echo -e "  ${BOLD}${CYAN}$1${RESET}"
    separator
}
