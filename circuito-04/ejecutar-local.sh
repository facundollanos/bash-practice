#!/usr/bin/env bash
set -euo pipefail
directorio_circuito=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd -- "$directorio_circuito"
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s pruebas -v
python3 validar_eventos.py
