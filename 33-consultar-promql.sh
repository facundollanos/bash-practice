#!/usr/bin/env bash
# Uso: bash 33-consultar-promql.sh URL_PROMETHEUS 'EXPRESION_PROMQL'
set -euo pipefail
umask 077
url_prometheus="${1:?Indicá URL de Prometheus}"
expresion_promql="${2:?Indicá expresión PromQL}"
[[ "$url_prometheus" == http://?* || "$url_prometheus" == https://?* ]] || { echo 'URL inválida.' >&2; exit 64; }
archivo_respuesta=$(mktemp)
trap 'rm -f -- "$archivo_respuesta"' EXIT
# --data-urlencode evita armar query strings manualmente.
curl --fail --silent --show-error --get --connect-timeout 3 --max-time 15 \
    --data-urlencode "query=$expresion_promql" --data-urlencode 'timeout=10s' \
    --output "$archivo_respuesta" "${url_prometheus%/}/api/v1/query"
python3 - "$archivo_respuesta" <<'PYCODE'
import json, sys
try:
    with open(sys.argv[1]) as archivo:
        respuesta = json.load(archivo)
    if respuesta.get("status") != "success":
        raise ValueError("Consulta no exitosa")
    resultado = respuesta["data"]
    if "resultType" not in resultado or "result" not in resultado:
        raise ValueError("Respuesta incompleta")
    print(json.dumps(resultado, indent=2, ensure_ascii=True))
except (OSError, ValueError, KeyError, TypeError):
    print("No se pudo interpretar la respuesta PromQL.", file=sys.stderr)
    sys.exit(2)
PYCODE
