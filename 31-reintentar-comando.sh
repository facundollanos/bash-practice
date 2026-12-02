#!/usr/bin/env bash
# Uso: bash 31-reintentar-comando.sh INTENTOS PAUSA_SEGUNDOS COMANDO [ARGUMENTOS...]
set -euo pipefail
cantidad_intentos="${1:?Indicá intentos}"
pausa_segundos="${2:?Indicá pausa en segundos}"
shift 2
[[ "$cantidad_intentos" =~ ^[0-9]{1,2}$ && "$pausa_segundos" =~ ^[0-9]{1,2}$ ]] || { echo 'Límites inválidos.' >&2; exit 64; }
cantidad_intentos=$((10#$cantidad_intentos))
pausa_segundos=$((10#$pausa_segundos))
(( cantidad_intentos >= 1 && cantidad_intentos <= 10 && pausa_segundos <= 60 && $# > 0 )) || { echo 'Usá 1..10 intentos, pausa 0..60 y un comando.' >&2; exit 64; }
for (( numero_intento=1; numero_intento<=cantidad_intentos; numero_intento++ )); do
    codigo_salida=0
    "$@" || codigo_salida=$?
    if (( codigo_salida == 0 )); then exit 0; fi
    printf 'Intento %s/%s falló con código %s.\n' "$numero_intento" "$cantidad_intentos" "$codigo_salida" >&2
    if (( numero_intento < cantidad_intentos )); then sleep "$pausa_segundos"; fi
done
exit "$codigo_salida"
