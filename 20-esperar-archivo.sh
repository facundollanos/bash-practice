#!/usr/bin/env bash
# Uso: bash 20-esperar-archivo.sh ARCHIVO [SEGUNDOS_MAXIMOS]
set -euo pipefail
ruta_archivo_esperado="${1:?Indicá el archivo esperado}"
tiempo_maximo_segundos="${2:-30}"
[[ "$tiempo_maximo_segundos" =~ ^[0-9]{1,4}$ ]] || { echo 'Tiempo inválido.' >&2; exit 64; }
tiempo_maximo_segundos=$((10#$tiempo_maximo_segundos))
(( tiempo_maximo_segundos <= 3600 )) || { echo 'Máximo: 3600 segundos.' >&2; exit 64; }
instante_limite=$((SECONDS + tiempo_maximo_segundos))
while true; do
    # Existir y tener datos NO significa que el productor haya terminado de escribir.
    if [[ -f "$ruta_archivo_esperado" && -s "$ruta_archivo_esperado" && -r "$ruta_archivo_esperado" ]]; then
        printf 'Archivo disponible: %q\n' "$ruta_archivo_esperado"
        exit 0
    fi
    if (( SECONDS >= instante_limite )); then
        printf 'Tiempo agotado esperando: %q\n' "$ruta_archivo_esperado" >&2
        exit 1
    fi
    sleep 1
done
