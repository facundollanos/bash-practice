#!/usr/bin/env bash
# Uso: bash 32-revisar-targets-prometheus.sh [URL_PROMETHEUS] [JOB]
set -euo pipefail
umask 077
url_prometheus="${1:-http://localhost:9090}"
job_esperado="${2:-api-practica}"
[[ "$url_prometheus" == http://?* || "$url_prometheus" == https://?* ]] || { echo 'URL inválida.' >&2; exit 64; }
archivo_respuesta=$(mktemp)
trap 'rm -f -- "$archivo_respuesta"' EXIT
curl --fail --silent --show-error --connect-timeout 3 --max-time 10 \
    --output "$archivo_respuesta" "${url_prometheus%/}/api/v1/targets?state=active"
python3 - "$archivo_respuesta" "$job_esperado" <<'PYCODE'
import json, sys
try:
    with open(sys.argv[1]) as archivo:
        respuesta = json.load(archivo)
    if respuesta.get("status") != "success":
        raise ValueError("Respuesta Prometheus no exitosa")
    objetivos = [objetivo for objetivo in respuesta["data"]["activeTargets"] if objetivo.get("labels", {}).get("job") == sys.argv[2]]
    if not objetivos:
        print("No hay targets activos del job indicado.", file=sys.stderr)
        sys.exit(2)
    fallos = 0
    for objetivo in objetivos:
        salud = objetivo.get("health", "unknown")
        print(json.dumps({"instance": objetivo.get("labels", {}).get("instance"), "health": salud}, ensure_ascii=True))
        fallos += salud != "up"
    sys.exit(1 if fallos else 0)
except (OSError, ValueError, KeyError, TypeError, AttributeError):
    print("No se pudo interpretar la respuesta de targets.", file=sys.stderr)
    sys.exit(2)
PYCODE
