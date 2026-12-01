#!/usr/bin/env bash
# Ejecutar únicamente cuando quieras construir y analizar una imagen local.
set -euo pipefail
directorio_circuito=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
for herramienta in docker trivy; do
    command -v "$herramienta" >/dev/null || { printf 'Falta %s\n' "$herramienta" >&2; exit 127; }
done
umask 077
directorio_reportes=$(mktemp -d "${TMPDIR:-/tmp}/circuito02-trivy-XXXXXX")
docker build -f "$directorio_circuito/06-trivy/Dockerfile" -t circuito-02:local "$directorio_circuito"
codigo_vulnerabilidades=0
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 10 \
    --format json --output "$directorio_reportes/vulnerabilidades.json" \
    circuito-02:local || codigo_vulnerabilidades=$?
# Generar inventario también si hubo hallazgos; fallos de esta operación sí detienen.
trivy image --format cyclonedx --output "$directorio_reportes/sbom.json" circuito-02:local
printf 'Reportes privados: %s\n' "$directorio_reportes"
exit "$codigo_vulnerabilidades"
