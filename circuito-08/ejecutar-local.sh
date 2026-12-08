#!/usr/bin/env bash
set -euo pipefail
umask 077
directorio_circuito=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd -- "$directorio_circuito"
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s pruebas -v
directorio_evidencias=$(mktemp -d "${TMPDIR:-/tmp}/circuito08-XXXXXX")
PYTHONDONTWRITEBYTECODE=1 python3 simular_recuperacion.py "$directorio_evidencias"
printf 'Evidencia privada: %s\n' "$directorio_evidencias"
