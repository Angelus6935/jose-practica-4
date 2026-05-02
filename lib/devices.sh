#!/bin/bash
# ============================================================
# lib/devices.sh — Inventario de dispositivos
# Proyecto: jose-practica-4
# Autor: Jose Angel Aponte | github.com/Angelus6935
# Labs activos: jose-practica-1 (EVE-NG) + jose-practica-2 (GNS3)
# Uso: source ~/netauto/lib/devices.sh
# ============================================================

# ------------------------------------------------------------
# INFRAESTRUCTURA
# ------------------------------------------------------------
JUMP_SERVER="192.168.249.145"
JUMP_USER="root"
JUMP_PASS="root"

EVE_NG="192.168.249.130"
GNS3_VM="192.168.249.250"

# ------------------------------------------------------------
# JOSE-PRACTICA-1 — EVE-NG / Cisco IOL
# Formato: "HOSTNAME|IP|SITE|TIPO|JUMP_HOST"
# TIPO: router / switch
# JUMP_HOST: para switches = IP del router gateway
#            para routers  = directo (vacío)
# ------------------------------------------------------------
LAB1_ROUTERS=(
    "BA-R1|192.168.249.10|Buenos Aires|router|"
    "BA-R2|192.168.249.11|Buenos Aires|router|"
    "BHA-R1|192.168.249.20|Bahia Blanca|router|"
    "BHA-R2|192.168.249.21|Bahia Blanca|router|"
    "NQ-R1|192.168.249.30|Neuquen|router|"
    "NQ-R2|192.168.249.31|Neuquen|router|"
    "NQSUB-R1|192.168.249.40|NQ-SUB|router|"
)

LAB1_SWITCHES=(
    "BA-SW-CORE|192.168.100.12|Buenos Aires|switch|192.168.249.10"
    "BA-SW-ACC|192.168.100.13|Buenos Aires|switch|192.168.249.10"
    "BHA-SW-CORE|192.168.100.22|Bahia Blanca|switch|192.168.249.20"
    "BHA-SW-ACC|192.168.100.23|Bahia Blanca|switch|192.168.249.20"
    "NQ-SW-CORE|192.168.100.32|Neuquen|switch|192.168.249.30"
    "NQ-SW-ACC|192.168.100.33|Neuquen|switch|192.168.249.30"
    "NQSUB-SW-ACC|192.168.100.41|NQ-SUB|switch|192.168.249.40"
)

# Credenciales lab1
LAB1_USER="admin"
LAB1_PASS="cisco123"

# ------------------------------------------------------------
# JOSE-PRACTICA-2 — GNS3 / FortiGate + MikroTik
# ------------------------------------------------------------
LAB2_DEVICES=(
    "SITE-A|192.168.249.148|FortiGate|fortigate|"
    "SITE-B|192.168.249.149|FortiGate|fortigate|"
    "INTERNET|192.168.249.147|MikroTik|mikrotik|"
)

# Credenciales lab2
FG_USER="admin"
FG_PASS="forti123"
MK_USER="admin"
MK_PASS="internet123"

# ------------------------------------------------------------
# FUNCIÓN HELPER: parsear campo de un entry
# Uso: get_field "BA-R1|192.168.249.10|Buenos Aires|router|" 2
#      → devuelve "192.168.249.10"
# ------------------------------------------------------------
get_field() {
    echo "$1" | cut -d'|' -f"$2"
}
