#!/usr/bin/env bash
# Uso: bash 23-comprobar-exclusiones-git.sh REPOSITORIO
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
directorio_repositorio="${1:?Indicá un repositorio Git}"
requerir git
git -C "$directorio_repositorio" rev-parse --git-dir >/dev/null
crear_reporte exclusiones-git
cantidad_incidencias=0
for ruta_de_prueba in .env .env.local .venv/archivo-de-prueba; do
    codigo_ignorado=0
    git -C "$directorio_repositorio" check-ignore --no-index --quiet -- "$ruta_de_prueba" || codigo_ignorado=$?
    if (( codigo_ignorado > 1 )); then echo 'Falló git check-ignore.' >&2; exit "$codigo_ignorado"; fi
    if (( codigo_ignorado == 1 )); then
        printf 'REVISAR: sin exclusión efectiva para %s\n' "$ruta_de_prueba"
        cantidad_incidencias=$((cantidad_incidencias + 1))
    fi
    # Ignorar no protege archivos ya preparados/versionados.
    if git -C "$directorio_repositorio" ls-files --error-unmatch -- "$ruta_de_prueba" > /dev/null 2>&1; then
        printf 'REVISAR: ya versionado/preparado: %s\n' "$ruta_de_prueba"
        cantidad_incidencias=$((cantidad_incidencias + 1))
    fi
done > "$REPORTE/exclusiones.txt"
cat "$REPORTE/exclusiones.txt"
printf 'Incidencias de política: %s\n' "$cantidad_incidencias"
if (( cantidad_incidencias > 0 )); then exit 1; fi
