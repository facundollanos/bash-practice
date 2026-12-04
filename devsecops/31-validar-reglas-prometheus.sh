#!/usr/bin/env bash
# Uso: bash 31-validar-reglas-prometheus.sh REGLAS_YAML
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
ruta_reglas="${1:?Indicá reglas Prometheus}"
[[ -f "$ruta_reglas" && -r "$ruta_reglas" ]] || { echo 'Archivo ilegible.' >&2; exit 64; }
ruta_reglas=$(realpath -e -- "$ruta_reglas")
requerir promtool
crear_reporte reglas-prometheus
codigo_validacion=0
promtool check rules "$ruta_reglas" > "$REPORTE/validacion.txt" \
    2> "$REPORTE/errores.txt" || codigo_validacion=$?
printf '%s\n' "$codigo_validacion" > "$REPORTE/codigo-salida.txt"
printf 'Reglas: código %s. Validar no equivale a probar la detección.\n' "$codigo_validacion"
exit "$codigo_validacion"
