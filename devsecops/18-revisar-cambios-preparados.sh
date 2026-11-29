#!/usr/bin/env bash
# Uso: bash 18-revisar-cambios-preparados.sh REPOSITORIO
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
directorio_repositorio="${1:?Indicá un repositorio Git}"
requerir git
git -C "$directorio_repositorio" rev-parse --git-dir >/dev/null
crear_reporte cambios-preparados
# Control de higiene: marcadores de conflicto y errores de espacios del diff staged.
# No es un detector general de vulnerabilidades ni analiza todo el historial.
codigo_revision=0
git -C "$directorio_repositorio" -c core.quotePath=true \
    diff --cached --check --no-ext-diff > "$REPORTE/revision.txt" \
    2> "$REPORTE/errores.txt" || codigo_revision=$?
# Un conflicto aún sin resolver puede no quedar cubierto por el diff: consultar índice.
git -C "$directorio_repositorio" ls-files --unmerged -z > "$REPORTE/sin-resolver.nul"
if [[ -s "$REPORTE/sin-resolver.nul" ]]; then
    echo 'El índice contiene conflictos sin resolver.' >> "$REPORTE/revision.txt"
    if (( codigo_revision == 0 )); then codigo_revision=1; fi
fi
# El reporte puede contener fragmentos de código: no publicarlo sin revisar.
if (( codigo_revision != 0 )); then
    echo 'Hay incidencias o un error: revisá los reportes.' >&2
else
    echo 'Sin incidencias bajo este control limitado.'
fi
printf '%s\n' "$codigo_revision" > "$REPORTE/codigo-salida.txt"
exit "$codigo_revision"
