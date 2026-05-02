#!/bin/bash
# ============================================================
# scripts/menu.sh — Menú interactivo NetAuto
# Proyecto: jose-practica-4
# Autor: Jose Angel Aponte | github.com/Angelus6935
# Uso: bash ~/netauto/scripts/menu.sh
#      o simplemente: netauto  (alias en ~/.bashrc)
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$(dirname "$SCRIPT_DIR")/lib"

source "$LIB_DIR/colors.sh"
source "$LIB_DIR/devices.sh"

# ------------------------------------------------------------
# BANNER
# ------------------------------------------------------------
show_banner() {
    clear
    echo ""
    echo -e "${BLUE}  ███╗   ██╗███████╗████████╗ █████╗ ██╗   ██╗████████╗ ██████╗ ${RESET}"
    echo -e "${BLUE}  ████╗  ██║██╔════╝╚══██╔══╝██╔══██╗██║   ██║╚══██╔══╝██╔═══██╗${RESET}"
    echo -e "${CYAN}  ██╔██╗ ██║█████╗     ██║   ███████║██║   ██║   ██║   ██║   ██║${RESET}"
    echo -e "${CYAN}  ██║╚██╗██║██╔══╝     ██║   ██╔══██║██║   ██║   ██║   ██║   ██║${RESET}"
    echo -e "${WHITE}  ██║ ╚████║███████╗   ██║   ██║  ██║╚██████╔╝   ██║   ╚██████╔╝${RESET}"
    echo -e "${WHITE}  ╚═╝  ╚═══╝╚══════╝   ╚═╝   ╚═╝  ╚═╝ ╚═════╝    ╚═╝    ╚═════╝ ${RESET}"
    echo ""
    separator
    echo -e "  ${BOLD}jose-practica-4${RESET} | Jose Angel Aponte | ${CYAN}github.com/Angelus6935${RESET}"
    echo -e "  Labs: ${GREEN}jose-practica-1${RESET} (EVE-NG/Cisco) + ${GREEN}jose-practica-2${RESET} (GNS3/FortiGate)"
    separator
    echo ""
}

# ------------------------------------------------------------
# MENÚ PRINCIPAL
# ------------------------------------------------------------
show_menu() {
    echo -e "  ${BOLD}${YELLOW}OPCIONES DISPONIBLES${RESET}"
    echo ""
    echo -e "  ${CYAN}[1]${RESET} Health Check — Ambos labs (completo)"
    echo -e "  ${CYAN}[2]${RESET} Health Check — Solo Lab 1 (EVE-NG/Cisco)"
    echo -e "  ${CYAN}[3]${RESET} Health Check — Solo Lab 2 (GNS3/FortiGate)"
    echo -e "  ${CYAN}[4]${RESET} Ver inventario de dispositivos"
    echo -e "  ${CYAN}[5]${RESET} Ver logs recientes"
    echo -e "  ${CYAN}[6]${RESET} Info del sistema (sysinfo)"
    echo -e "  ${RED}[0]${RESET} Salir"
    echo ""
    separator
    echo -ne "  ${BOLD}Seleccioná una opción: ${RESET}"
}

# ------------------------------------------------------------
# ACCIÓN: Mostrar inventario
# ------------------------------------------------------------
show_inventory() {
    section "INVENTARIO — jose-practica-1 (EVE-NG / Cisco IOL)"

    echo -e "  ${BOLD}${YELLOW}ROUTERS:${RESET}"
    printf "  %-15s %-18s %-15s\n" "HOSTNAME" "IP" "SITE"
    echo -e "  ${BLUE}──────────────────────────────────────────────────${RESET}"
    for entry in "${LAB1_ROUTERS[@]}"; do
        hostname=$(get_field "$entry" 1)
        ip=$(get_field "$entry" 2)
        site=$(get_field "$entry" 3)
        printf "  ${GREEN}%-15s${RESET} %-18s %-15s\n" "$hostname" "$ip" "$site"
    done

    echo ""
    echo -e "  ${BOLD}${YELLOW}SWITCHES (acceso via router):${RESET}"
    printf "  %-15s %-18s %-15s %-18s\n" "HOSTNAME" "IP" "SITE" "JUMP HOST"
    echo -e "  ${BLUE}──────────────────────────────────────────────────${RESET}"
    for entry in "${LAB1_SWITCHES[@]}"; do
        hostname=$(get_field "$entry" 1)
        ip=$(get_field "$entry" 2)
        site=$(get_field "$entry" 3)
        jump=$(get_field "$entry" 5)
        printf "  ${GREEN}%-15s${RESET} %-18s %-15s %-18s\n" "$hostname" "$ip" "$site" "$jump"
    done

    section "INVENTARIO — jose-practica-2 (GNS3 / FortiGate + MikroTik)"
    printf "  %-12s %-18s %-12s\n" "HOSTNAME" "IP" "TIPO"
    echo -e "  ${BLUE}──────────────────────────────────────────────────${RESET}"
    for entry in "${LAB2_DEVICES[@]}"; do
        hostname=$(get_field "$entry" 1)
        ip=$(get_field "$entry" 2)
        tipo=$(get_field "$entry" 3)
        printf "  ${GREEN}%-12s${RESET} %-18s %-12s\n" "$hostname" "$ip" "$tipo"
    done
    echo ""
}

# ------------------------------------------------------------
# ACCIÓN: Ver logs recientes
# ------------------------------------------------------------
show_logs() {
    section "LOGS RECIENTES"
    LOG_DIR="$(dirname "$SCRIPT_DIR")/logs"
    if ls "$LOG_DIR"/health_*.log &>/dev/null 2>&1; then
        echo -e "  ${INFO} Últimos 5 archivos de log:\n"
        ls -lt "$LOG_DIR"/health_*.log | head -5 | while read -r line; do
            echo -e "  ${CYAN}▸${RESET} $line"
        done
        echo ""
        echo -ne "  ${BOLD}¿Ver el último log? [s/N]: ${RESET}"
        read -r resp
        if [[ "$resp" =~ ^[sS]$ ]]; then
            latest=$(ls -t "$LOG_DIR"/health_*.log | head -1)
            echo ""
            cat "$latest"
        fi
    else
        echo -e "  ${WARN} No hay logs todavía. Ejecutá un health check primero."
    fi
    echo ""
}

# ------------------------------------------------------------
# ACCIÓN: Sysinfo
# ------------------------------------------------------------
show_sysinfo() {
    section "INFO DEL SISTEMA"
    NETAUTO_DIR="$(dirname "$SCRIPT_DIR")"
    if [ -f "$NETAUTO_DIR/scripts/sysinfo.sh" ]; then
        bash "$NETAUTO_DIR/scripts/sysinfo.sh"
    else
        echo -e "  ${INFO} Hostname  : $(hostname)"
        echo -e "  ${INFO} IP        : $(hostname -I | awk '{print $1}')"
        echo -e "  ${INFO} Uptime    : $(uptime -p)"
        echo -e "  ${INFO} Memoria   : $(free -h | awk '/Mem/{print $3"/"$2}')"
        echo -e "  ${INFO} Disco     : $(df -h / | awk 'NR==2{print $3"/"$2" ("$5")"}')"
        echo -e "  ${INFO} Fecha     : $(date '+%Y-%m-%d %H:%M:%S')"
    fi
    echo ""
}

# ------------------------------------------------------------
# MAIN LOOP
# ------------------------------------------------------------
while true; do
    show_banner
    show_menu
    read -r opcion

    case "$opcion" in
        1)
            bash "$SCRIPT_DIR/health_check.sh"
            echo -ne "\n  ${BOLD}Presioná Enter para continuar...${RESET}"
            read -r
            ;;
        2)
            bash "$SCRIPT_DIR/health_check.sh" --lab1
            echo -ne "\n  ${BOLD}Presioná Enter para continuar...${RESET}"
            read -r
            ;;
        3)
            bash "$SCRIPT_DIR/health_check.sh" --lab2
            echo -ne "\n  ${BOLD}Presioná Enter para continuar...${RESET}"
            read -r
            ;;
        4)
            show_inventory
            echo -ne "  ${BOLD}Presioná Enter para continuar...${RESET}"
            read -r
            ;;
        5)
            show_logs
            echo -ne "  ${BOLD}Presioná Enter para continuar...${RESET}"
            read -r
            ;;
        6)
            show_sysinfo
            echo -ne "  ${BOLD}Presioná Enter para continuar...${RESET}"
            read -r
            ;;
        0)
            echo ""
            echo -e "  ${GREEN}Hasta luego, Jose Angel.${RESET}"
            echo ""
            exit 0
            ;;
        *)
            echo -e "\n  ${WARN} Opción inválida. Intentá de nuevo."
            sleep 1
            ;;
    esac
done
