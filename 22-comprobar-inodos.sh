#!/usr/bin/env bash
# Uso: bash 22-comprobar-inodos.sh [RUTA] [UMBRAL_PORCENTAJE]
set -euo pipefail
ruta_sistema_archivos="${1:-/}"
umbral_porcentaje="${2:-80}"
[[ "$umbral_porcentaje" =~ ^[0-9]{1,3}$ ]] || { echo 'Umbral inválido.' >&2; exit 64; }
umbral_porcentaje=$((10#$umbral_porcentaje))
(( umbral_porcentaje >= 1 && umbral_porcentaje <= 100 )) || { echo 'Usá entre 1 y 100.' >&2; exit 64; }
# GNU df: ipcent solicita el porcentaje de inodos, no el espacio en bytes.
porcentaje_inodos=$(LC_ALL=C df --output=ipcent -- "$ruta_sistema_archivos" | \
    awk 'NR == 2 {gsub(/[%[:space:]]/, ""); print}')
[[ "$porcentaje_inodos" =~ ^[0-9]+$ ]] || { echo 'El sistema no informa un porcentaje de inodos utilizable.' >&2; exit 2; }
printf 'Inodos usados: %s%%; umbral: %s%%\n' "$porcentaje_inodos" "$umbral_porcentaje"
if (( porcentaje_inodos >= umbral_porcentaje )); then
    echo 'ALERTA: umbral de inodos alcanzado.' >&2
    exit 1
fi
