#!/usr/bin/env bash
# Uso: bash 20-generar-sbom.sh IMAGEN:TAG
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
referencia_imagen="${1:?Indicá una imagen de contenedor}"
[[ "$referencia_imagen" != -* ]] || { echo 'Referencia inválida.' >&2; exit 64; }
requerir trivy
crear_reporte sbom
ruta_inventario_componentes="$REPORTE/sbom.cyclonedx.json"
# Inventario de componentes, no evaluación ni bloqueo por vulnerabilidades.
ejecutar trivy image --format cyclonedx --output "$ruta_inventario_componentes" \
    "$referencia_imagen"
