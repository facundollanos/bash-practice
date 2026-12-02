#!/usr/bin/env bash
# Uso: bash 27-buscar-claves-en-indice.sh REPOSITORIO
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
directorio_repositorio="${1:?Indicá repositorio}"
requerir git
git -C "$directorio_repositorio" rev-parse --git-dir >/dev/null
crear_reporte claves-indice
# Solo nombres de archivos: no imprime claves. Revisa TODO el índice, no historial.
codigo_busqueda=0
git -C "$directorio_repositorio" grep --cached --no-ext-grep -I -l -z -E \
    -e '-----BEGIN (RSA |EC |DSA |OPENSSH |ENCRYPTED )?PRIVATE KEY-----' \
    > "$REPORTE/archivos.nul" 2> "$REPORTE/errores.txt" || codigo_busqueda=$?
if (( codigo_busqueda > 1 )); then exit "$codigo_busqueda"; fi
while IFS= read -r -d '' ruta_archivo; do
    printf '%q\n' "$ruta_archivo"
done < "$REPORTE/archivos.nul" > "$REPORTE/archivos.txt"
cat "$REPORTE/archivos.txt"
if (( codigo_busqueda == 0 )); then
    echo 'Hay marcadores de clave privada para revisar.' >&2
    exit 1
fi
echo 'Sin coincidencias con estos patrones; no equivale a ausencia de secretos.'
