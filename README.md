# jose-practica-4 — NOC Toolkit | Jump Server Automation

**Autor:** Jose Angel Aponte | [github.com/Angelus6935](https://github.com/Angelus6935)  
**Stack:** Bash · SSH · sshpass · Ubuntu 16.04 (Jump Server)  
**Labs activos:** jose-practica-1 (EVE-NG/Cisco) + jose-practica-2 (GNS3/FortiGate)  
**Jump Server:** jumpserver-ba (192.168.249.145)

---

## Descripcion | Description

NOC Toolkit implementado sobre Ubuntu Jump Server. Centraliza el monitoreo,
verificacion de salud y deteccion de cambios de estado de 17 dispositivos
distribuidos en dos laboratorios de red.

NOC Toolkit implemented on Ubuntu Jump Server. Centralizes monitoring,
health verification and state change detection across 17 network devices
in two network labs.

---

## Estructura | Structure

```
jose-practica-4/
├── lib/
│   ├── colors.sh          # Libreria de colores ANSI
│   └── devices.sh         # Inventario 17 dispositivos (2 labs)
├── scripts/
│   ├── menu.sh            # Menu interactivo con banner
│   ├── health_check.sh    # Health check 34 checks (PING + SSH)
│   ├── ops1.sh            # BGP Link State Checker (8 peers)
│   ├── ops2.sh            # Internal Link Checker (HA + HSRP + LAN)
│   ├── ops-diff.sh        # Comparador de estados entre ejecuciones
│   └── setup_users.sh     # Automatizacion creacion de usuarios
├── docs/
│   ├── jose-practica-4_Manual_Tecnico_v1.pdf
│   └── Manual_Tecnico_NetAuto_v1.pdf
├── logs/                  # Logs auto-generados (gitignored)
├── reports/               # Reportes y capturas
└── .gitignore
```

---

## Comandos NOC | NOC Commands

| Comando | Funcion | Checks |
|---------|---------|--------|
| `netauto` | Menu interactivo con 6 opciones | — |
| `hcheck` | Health check todos los dispositivos | 34 checks |
| `ops1` | BGP Link State Checker | 8 peers eBGP + iBGP |
| `ops2` | Internal Link State Checker | HA + HSRP + LAN |
| `opsdiff` | Diff entre ultimas 2 ejecuciones | ops1 + ops2 |

---

## Inventario — jose-practica-1 (EVE-NG / Cisco IOL)

| Hostname | IP | Site | Tipo | Acceso |
|---|---|---|---|---|
| BA-R1 | 192.168.249.10 | Buenos Aires | Router | Directo |
| BA-R2 | 192.168.249.11 | Buenos Aires | Router | Directo |
| BHA-R1 | 192.168.249.20 | Bahia Blanca | Router | Directo |
| BHA-R2 | 192.168.249.21 | Bahia Blanca | Router | Directo |
| NQ-R1 | 192.168.249.30 | Neuquen | Router | Directo |
| NQ-R2 | 192.168.249.31 | Neuquen | Router | Directo |
| NQSUB-R1 | 192.168.249.40 | NQ-SUB | Router | Directo |
| BA-SW-CORE | 192.168.100.12 | Buenos Aires | Switch | via BA-R1 |
| BA-SW-ACC | 192.168.100.13 | Buenos Aires | Switch | via BA-R1 |
| BHA-SW-CORE | 192.168.100.22 | Bahia Blanca | Switch | via BHA-R1 |
| BHA-SW-ACC | 192.168.100.23 | Bahia Blanca | Switch | via BHA-R1 |
| NQ-SW-CORE | 192.168.100.32 | Neuquen | Switch | via NQ-R1 |
| NQ-SW-ACC | 192.168.100.33 | Neuquen | Switch | via NQ-R1 |
| NQSUB-SW-ACC | 192.168.100.41 | NQ-SUB | Switch | via NQSUB-R1 |

## Inventario — jose-practica-2 (GNS3 / FortiGate + MikroTik)

| Hostname | IP | Tipo | AS |
|---|---|---|---|
| SITE-A | 192.168.249.148 | FortiGate FG-A | AS65004 |
| SITE-B | 192.168.249.149 | FortiGate FG-B | AS65005 |
| INTERNET | 192.168.249.147 | MikroTik CHR | Dual-WAN |

---

## Peers BGP Monitoreados | Monitored BGP Peers

| Enlace | Tipo | Interfaces | AS |
|---|---|---|---|
| BA-R1 ↔ BHA-R1 | eBGP | e0/1.10 ↔ e0/1.10 | 65001↔65002 |
| BA-R2 ↔ BHA-R2 | eBGP | e0/1.10 ↔ e0/1.10 | 65001↔65002 |
| BA-R1 ↔ NQ-R1 | eBGP | e0/2.20 ↔ e0/2.20 | 65001↔65003 |
| BA-R2 ↔ NQ-R2 | eBGP | e0/2.20 ↔ e0/2.20 | 65001↔65003 |
| BHA-R1 ↔ NQ-R1 | eBGP | e0/2.20 ↔ e0/1.20 | 65002↔65003 |
| BHA-R2 ↔ NQ-R2 | eBGP | e0/2.20 ↔ e0/1.20 | 65002↔65003 |
| NQ-R1 ↔ NQSUB-R1 | iBGP | e1/1.40 ↔ e0/1.40 | 65003 |
| NQ-R2 ↔ NQSUB-R1 | iBGP | e1/1.40 ↔ e0/2.40 | 65003 |

---

## Resultados | Results

```
Health Check  : 34/34 OK  | 0 Failed
BGP (ops1)    :  8/8 ESTABLISHED | Sin alertas
Internos (ops2): 10/10 OK | HSRP Active/Standby confirmado
```

---

## Usuarios del Sistema | System Users

| Usuario | Privilegios | Comandos |
|---|---|---|
| jose-support-engineer-admin | sudo completo | netauto hcheck ops1 ops2 opsdiff |
| jose-support-engineer | sin sudo | netauto hcheck ops1 ops2 opsdiff |

---

## Setup en Jump Server

```bash
# 1. Clonar repositorio
git clone https://github.com/Angelus6935/jose-practica-4.git ~/netauto

# 2. Dar permisos de ejecucion
chmod +x ~/netauto/lib/*.sh
chmod +x ~/netauto/scripts/*.sh

# 3. Crear usuarios
bash ~/netauto/scripts/setup_users.sh

# 4. Agregar aliases a ~/.bashrc (via Python para evitar corrupcion)
python3 -c "
b = '/root/.bashrc'
import re
lines = open(b).readlines()
lines = [l for l in lines if not re.search(r'alias (netauto|hcheck|ops)', l)]
scripts = ['menu.sh','health_check.sh','ops1.sh','ops2.sh','ops-diff.sh']
names = ['netauto','hcheck','ops1','ops2','opsdiff']
for n, s in zip(names, scripts):
    lines.append(\"alias \" + n + \"='bash ~/netauto/scripts/\" + s + \"'\n\")
open(b,'w').writelines(lines)
"
source ~/.bashrc
```

---

## Proyectos Relacionados | Related Projects

- [jose-practica-1](https://github.com/Angelus6935/jose-practica-1) — EVE-NG | Cisco IOL | OSPF + BGP + HSRP
- [jose-practica-2](https://github.com/Angelus6935/jose-practica-2) — GNS3 | FortiGate NSE4 | VPN + SD-WAN
- [jose-practica-3-banco](https://github.com/Angelus6935/jose-practica-3-banco) — EVE-NG | Red Bancaria | 4 AS

---

*Manual Tecnico v1.0 | Mayo 2026 | Buenos Aires, Argentina*
