#!/usr/bin/env bash
# Uso: bash 21-checkov-actions.sh DIRECTORIO_WORKFLOWS
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
directorio_workflows="${1:?Indicá .github/workflows del proyecto}"
[[ -d "$directorio_workflows" ]] || { echo 'Directorio inexistente.' >&2; exit 64; }
directorio_workflows=$(realpath -e -- "$directorio_workflows")
requerir checkov
crear_reporte checkov-actions
codigo_analisis=0
checkov --directory "$directorio_workflows" --framework github_actions --output json \
    > "$REPORTE/checkov-actions.json" 2> "$REPORTE/errores.txt" || codigo_analisis=$?
printf '%s\n' "$codigo_analisis" > "$REPORTE/codigo-salida.txt"
printf 'Checkov finalizó con código %s. Revisá cobertura y hallazgos.\n' "$codigo_analisis"
exit "$codigo_analisis"
