#!/usr/bin/env bash
# Uso: bash 34-generar-trafico-local.sh [PUERTO] [CANTIDAD]
set -euo pipefail
puerto_api="${1:-8005}"
cantidad_peticiones="${2:-10}"
[[ "$puerto_api" =~ ^[0-9]{1,5}$ && "$cantidad_peticiones" =~ ^[0-9]{1,2}$ ]] || { echo 'Argumentos inválidos.' >&2; exit 64; }
puerto_api=$((10#$puerto_api))
cantidad_peticiones=$((10#$cantidad_peticiones))
(( puerto_api >= 1 && puerto_api <= 65535 && cantidad_peticiones >= 1 && cantidad_peticiones <= 50 )) || { echo 'Puerto 1..65535 y cantidad 1..50.' >&2; exit 64; }
cantidad_fallos=0
for (( numero_peticion=1; numero_peticion<=cantidad_peticiones; numero_peticion++ )); do
    # Una de cada cinco consulta el error intencional del laboratorio.
    ruta_peticion=/work
    codigo_esperado=200
    if (( numero_peticion % 5 == 0 )); then ruta_peticion=/fail; codigo_esperado=500; fi
    codigo_http=''
    if codigo_http=$(curl --silent --show-error --noproxy '*' --connect-timeout 2 --max-time 5 \
        --output /dev/null --write-out '%{http_code}' "http://127.0.0.1:$puerto_api$ruta_peticion"); then
        if [[ "$codigo_http" != "$codigo_esperado" ]]; then cantidad_fallos=$((cantidad_fallos + 1)); fi
    else
        cantidad_fallos=$((cantidad_fallos + 1))
    fi
    printf '%s\t%s\t%s\n' "$numero_peticion" "$ruta_peticion" "$codigo_http"
    if (( numero_peticion < cantidad_peticiones )); then sleep 0.2; fi
done
# Código 0: comportamiento esperado de la demo, NO ausencia de respuestas 500.
if (( cantidad_fallos > 0 )); then exit 1; fi
