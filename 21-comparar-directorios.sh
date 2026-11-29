#!/usr/bin/env bash
# Uso: bash 21-comparar-directorios.sh DIRECTORIO_A DIRECTORIO_B
set -euo pipefail
directorio_original="${1:?Indicá el primer directorio}"
directorio_comparacion="${2:?Indicá el segundo directorio}"
[[ -d "$directorio_original" && -d "$directorio_comparacion" ]] || { echo 'Se requieren dos directorios.' >&2; exit 64; }
# GNU diff compara contenido y nombres; no copia ni elimina archivos.
# --no-dereference compara enlaces como enlaces, sin seguir sus destinos.
codigo_comparacion=0
diff --recursive --brief --no-dereference -- \
    "$directorio_original" "$directorio_comparacion" || codigo_comparacion=$?
case "$codigo_comparacion" in
    0) echo 'Sin diferencias de contenido detectadas.' ;;
    1) echo 'Hay diferencias: revisar las rutas indicadas.' >&2 ;;
    *) echo 'Comparación incompleta por error.' >&2 ;;
esac
exit "$codigo_comparacion"
