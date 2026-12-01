#!/usr/bin/env bash
# Uso: bash 25-guardar-copia-log.sh LOG DIRECTORIO_DESTINO
set -euo pipefail
umask 077
ruta_log_origen="${1:?Indicá un log}"
directorio_destino="${2:?Indicá dónde guardar la copia}"
[[ -f "$ruta_log_origen" && -r "$ruta_log_origen" ]] || { echo 'Log ilegible.' >&2; exit 64; }
mkdir -p -- "$directorio_destino"
ruta_copia_comprimida=$(mktemp "$directorio_destino/log-$(date +%Y%m%d-%H%M%S)-XXXXXX.gz")
copia_completa=0
trap 'if (( copia_completa == 0 )); then rm -f -- "$ruta_copia_comprimida"; fi' EXIT
# No rota/trunca el log original; para rotación real usar logrotate según el servicio.
gzip -c -- "$ruta_log_origen" > "$ruta_copia_comprimida"
gzip -t -- "$ruta_copia_comprimida"
copia_completa=1
printf 'Copia privada: %s\n' "$ruta_copia_comprimida"
