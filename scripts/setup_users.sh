#!/bin/bash
# ============================================================
# setup_users.sh — Configuración de usuarios del Jump Server
# Proyecto: jose-practica-4
# Autor: Jose Angel Aponte | github.com/Angelus6935
#
# Usuarios creados:
#   jose-support-engineer-admin → sudo completo (igual a root)
#   jose-support-engineer       → solo menú netauto (sin sudo)
#
# Uso: bash setup_users.sh
# Requiere: ejecutarse como root
# ============================================================

# ------------------------------------------------------------
# VARIABLES
# ------------------------------------------------------------
HOSTNAME_NEW="jumpserver-ba"
NETAUTO_DIR="/root/netauto"

USER_ADMIN="jose-support-engineer-admin"
USER_ADMIN_PASS="Admin2026!"

USER_VIEWER="jose-support-engineer"
USER_VIEWER_PASS="Support2026!"

# Colores inline (no depende de colors.sh)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

OK="${GREEN}[  OK  ]${RESET}"
FAIL="${RED}[ FAIL ]${RESET}"
INFO="${CYAN}[ INFO ]${RESET}"

# ------------------------------------------------------------
# FUNCIONES
# ------------------------------------------------------------
log()  { echo -e "$1"; }
step() { echo -e "\n${BOLD}${YELLOW}▸ $1${RESET}"; }
die()  { echo -e "${FAIL} $1"; exit 1; }

check_root() {
    if [ "$EUID" -ne 0 ]; then
        die "Este script debe ejecutarse como root. Usá: sudo bash setup_users.sh"
    fi
}

set_hostname() {
    step "Configurando hostname → $HOSTNAME_NEW"
    hostnamectl set-hostname "$HOSTNAME_NEW"
    # Actualizar /etc/hosts
    if ! grep -q "$HOSTNAME_NEW" /etc/hosts; then
        sed -i "s/127.0.1.1.*/127.0.1.1\t$HOSTNAME_NEW/" /etc/hosts
    fi
    log "  $OK Hostname configurado: $HOSTNAME_NEW"
}

create_admin_user() {
    step "Creando usuario admin: $USER_ADMIN"

    if id "$USER_ADMIN" &>/dev/null; then
        log "  ${INFO} Usuario $USER_ADMIN ya existe — omitiendo creación"
    else
        useradd -m -s /bin/bash "$USER_ADMIN"
        echo "$USER_ADMIN:$USER_ADMIN_PASS" | chpasswd
        log "  $OK Usuario creado: $USER_ADMIN"
    fi

    # Agregar a grupo sudo
    usermod -aG sudo "$USER_ADMIN"
    log "  $OK Agregado al grupo sudo"

    # Copiar netauto al home del admin
    cp -r "$NETAUTO_DIR" "/home/$USER_ADMIN/netauto"
    chown -R "$USER_ADMIN:$USER_ADMIN" "/home/$USER_ADMIN/netauto"
    log "  $OK Netauto copiado a /home/$USER_ADMIN/"

    # Configurar .bashrc del admin
    cat >> "/home/$USER_ADMIN/.bashrc" << EOF

# === NetAuto aliases ===
alias netauto='bash ~/netauto/scripts/menu.sh'
alias hcheck='bash ~/netauto/scripts/health_check.sh'
alias ll='ls -alF'
EOF
    log "  $OK Aliases configurados en .bashrc"
}

create_viewer_user() {
    step "Creando usuario restringido: $USER_VIEWER"

    if id "$USER_VIEWER" &>/dev/null; then
        log "  ${INFO} Usuario $USER_VIEWER ya existe — omitiendo creación"
    else
        useradd -m -s /bin/bash "$USER_VIEWER"
        echo "$USER_VIEWER:$USER_VIEWER_PASS" | chpasswd
        log "  $OK Usuario creado: $USER_VIEWER"
    fi

    # NO agregar a sudo — acceso restringido

    # Copiar netauto al home del viewer
    cp -r "$NETAUTO_DIR" "/home/$USER_VIEWER/netauto"
    chown -R "$USER_VIEWER:$USER_VIEWER" "/home/$USER_VIEWER/netauto"
    log "  $OK Netauto copiado a /home/$USER_VIEWER/"

    # Configurar .bashrc — arranca el menú automáticamente al loguear
    cat >> "/home/$USER_VIEWER/.bashrc" << EOF

# === NetAuto — acceso restringido ===
alias netauto='bash ~/netauto/scripts/menu.sh'
alias hcheck='bash ~/netauto/scripts/health_check.sh'

# Menú automático al login
bash ~/netauto/scripts/menu.sh
EOF
    log "  $OK Menú automático configurado al login"

    # Restringir sudo explícitamente (doble seguridad)
    echo "$USER_VIEWER ALL=(ALL) !ALL" > "/etc/sudoers.d/$USER_VIEWER"
    chmod 440 "/etc/sudoers.d/$USER_VIEWER"
    log "  $OK Sudo bloqueado para $USER_VIEWER"
}

print_summary() {
    echo ""
    echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "  ${BOLD}RESUMEN — Setup completado${RESET}"
    echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo ""
    echo -e "  ${BOLD}Hostname:${RESET}       $HOSTNAME_NEW"
    echo ""
    echo -e "  ${BOLD}Usuario admin:${RESET}"
    echo -e "    Login    : $USER_ADMIN"
    echo -e "    Password : $USER_ADMIN_PASS"
    echo -e "    Acceso   : sudo completo + menú netauto"
    echo ""
    echo -e "  ${BOLD}Usuario viewer:${RESET}"
    echo -e "    Login    : $USER_VIEWER"
    echo -e "    Password : $USER_VIEWER_PASS"
    echo -e "    Acceso   : solo menú netauto (sin sudo)"
    echo ""
    echo -e "  ${BOLD}Probar con:${RESET}"
    echo -e "    ${CYAN}ssh $USER_ADMIN@192.168.249.145${RESET}"
    echo -e "    ${CYAN}ssh $USER_VIEWER@192.168.249.145${RESET}"
    echo ""
    echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "  ${GREEN}${BOLD}✔ Jump Server configurado correctamente${RESET}"
    echo ""
}

# ------------------------------------------------------------
# MAIN
# ------------------------------------------------------------
clear
echo ""
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "  ${BOLD}SETUP USUARIOS — jumpserver-ba${RESET}"
echo -e "  jose-practica-4 | github.com/Angelus6935"
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

check_root
set_hostname
create_admin_user
create_viewer_user
print_summary
