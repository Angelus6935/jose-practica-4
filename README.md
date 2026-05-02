# jose-practica-4 — NetAuto Shell Toolkit

**Autor:** Jose Angel Aponte | [github.com/Angelus6935](https://github.com/Angelus6935)  
**Stack:** Bash · SSH · sshpass · Ubuntu 16.04 (Jump Server)  
**Labs activos:** jose-practica-1 (EVE-NG/Cisco) + jose-practica-2 (GNS3/FortiGate)

---

## Estructura

```
jose-practica-4/
├── lib/
│   ├── colors.sh       # Librería de colores ANSI
│   └── devices.sh      # Inventario de dispositivos (2 labs)
├── scripts/
│   ├── health_check.sh # Ping + SSH check a todos los dispositivos
│   └── menu.sh         # Menú interactivo principal
├── logs/               # Health check logs (auto-generados)
├── reports/            # Reportes y capturas
└── .gitignore
```

## Inventario — jose-practica-1 (EVE-NG / Cisco IOL)

| Hostname | IP | Site | Tipo |
|---|---|---|---|
| BA-R1 | 192.168.249.10 | Buenos Aires | Router |
| BA-R2 | 192.168.249.11 | Buenos Aires | Router |
| BHA-R1 | 192.168.249.20 | Bahía Blanca | Router |
| BHA-R2 | 192.168.249.21 | Bahía Blanca | Router |
| NQ-R1 | 192.168.249.30 | Neuquén | Router |
| NQ-R2 | 192.168.249.31 | Neuquén | Router |
| NQSUB-R1 | 192.168.249.40 | NQ-SUB | Router |
| BA-SW-CORE | 192.168.100.12 | Buenos Aires | Switch (via BA-R1) |
| BA-SW-ACC | 192.168.100.13 | Buenos Aires | Switch (via BA-R1) |
| BHA-SW-CORE | 192.168.100.22 | Bahía Blanca | Switch (via BHA-R1) |
| BHA-SW-ACC | 192.168.100.23 | Bahía Blanca | Switch (via BHA-R1) |
| NQ-SW-CORE | 192.168.100.32 | Neuquén | Switch (via NQ-R1) |
| NQ-SW-ACC | 192.168.100.33 | Neuquén | Switch (via NQ-R1) |
| NQSUB-SW-ACC | 192.168.100.41 | NQ-SUB | Switch (via NQSUB-R1) |

## Inventario — jose-practica-2 (GNS3 / FortiGate + MikroTik)

| Hostname | IP | Tipo |
|---|---|---|
| SITE-A | 192.168.249.148 | FortiGate FG-A |
| SITE-B | 192.168.249.149 | FortiGate FG-B |
| INTERNET | 192.168.249.147 | MikroTik CHR |

## Uso rápido

```bash
# Menú interactivo completo
bash ~/netauto/scripts/menu.sh

# Health check ambos labs
bash ~/netauto/scripts/health_check.sh

# Health check individual
bash ~/netauto/scripts/health_check.sh --lab1
bash ~/netauto/scripts/health_check.sh --lab2

# Aliases (configurar en ~/.bashrc)
netauto   # abre el menú
hcheck    # health check completo
```

## Setup en Jump Server

```bash
# 1. Clonar repositorio
git clone https://github.com/Angelus6935/jose-practica-4.git ~/netauto

# 2. Dar permisos de ejecución
chmod +x ~/netauto/lib/*.sh
chmod +x ~/netauto/scripts/*.sh

# 3. Agregar aliases a ~/.bashrc
echo "alias netauto='bash ~/netauto/scripts/menu.sh'" >> ~/.bashrc
echo "alias hcheck='bash ~/netauto/scripts/health_check.sh'" >> ~/.bashrc
source ~/.bashrc
```
