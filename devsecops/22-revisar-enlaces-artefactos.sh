#!/usr/bin/env bash
# Uso: bash 22-revisar-enlaces-artefactos.sh DIRECTORIO_ARTEFACTOS
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
directorio_artefactos="${1:?Indicá carpeta de artefactos}"
[[ -d "$directorio_artefactos" && ! -L "$directorio_artefactos" ]] || { echo 'Indicá un directorio normal, no un enlace.' >&2; exit 64; }
directorio_artefactos=$(realpath -e -- "$directorio_artefactos")
requerir find
crear_reporte enlaces-artefactos
# Política conservadora para paquetes que no deberían incluir enlaces simbólicos.
# Nunca sigue ni resuelve el destino de los enlaces encontrados.
find -P "$directorio_artefactos" -xdev -type l -print0 > "$REPORTE/enlaces.nul"
cantidad_enlaces=0
while IFS= read -r -d '' ruta_enlace; do
    printf '%q\n' "$ruta_enlace"
    cantidad_enlaces=$((cantidad_enlaces + 1))
done < "$REPORTE/enlaces.nul" > "$REPORTE/enlaces.txt"
cat "$REPORTE/enlaces.txt"
printf 'Enlaces a revisar: %s\n' "$cantidad_enlaces"
if (( cantidad_enlaces > 0 )); then exit 1; fi
