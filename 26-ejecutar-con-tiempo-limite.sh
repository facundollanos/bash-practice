#!/usr/bin/env bash
# Uso: bash 26-ejecutar-con-tiempo-limite.sh SEGUNDOS COMANDO [ARGUMENTOS...]
set -euo pipefail
tiempo_maximo_segundos="${1:?Indicá segundos máximos}"
shift
[[ "$tiempo_maximo_segundos" =~ ^[0-9]{1,4}$ ]] || { echo 'Tiempo inválido.' >&2; exit 64; }
tiempo_maximo_segundos=$((10#$tiempo_maximo_segundos))
(( tiempo_maximo_segundos >= 1 && tiempo_maximo_segundos <= 3600 && $# > 0 )) || { echo 'Usá 1..3600 segundos y un comando.' >&2; exit 64; }
command -v timeout >/dev/null || { echo 'Falta GNU timeout.' >&2; exit 127; }
# TERM al alcanzar el límite; KILL cinco segundos después si no termina.
# No usa eval: conserva cada argumento del comando.
codigo_ejecucion=0
timeout --kill-after=5s "${tiempo_maximo_segundos}s" "$@" || codigo_ejecucion=$?
printf 'Código de ejecución: %s\n' "$codigo_ejecucion" >&2
exit "$codigo_ejecucion"
