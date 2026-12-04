#!/usr/bin/env bash
# Uso: bash 30-validar-metricas-prometheus.sh ARCHIVO_METRICAS
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
ruta_metricas="${1:?Indicá archivo de métricas de texto}"
[[ -f "$ruta_metricas" && -r "$ruta_metricas" ]] || { echo 'Archivo ilegible.' >&2; exit 64; }
requerir promtool
crear_reporte formato-metricas
# No transmite métricas; promtool puede incluir fragmentos en stderr: reporte privado.
codigo_validacion=0
promtool check metrics < "$ruta_metricas" > "$REPORTE/validacion.txt" \
    2> "$REPORTE/errores.txt" || codigo_validacion=$?
printf '%s\n' "$codigo_validacion" > "$REPORTE/codigo-salida.txt"
printf 'Validación promtool: código %s.\n' "$codigo_validacion"
exit "$codigo_validacion"
