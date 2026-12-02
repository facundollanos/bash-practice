#!/usr/bin/env bash
# Uso: bash 30-validar-jsonl.sh ARCHIVO_JSONL
set -euo pipefail
ruta_archivo_jsonl="${1:?Indicá un JSON por línea}"
[[ -f "$ruta_archivo_jsonl" && -r "$ruta_archivo_jsonl" ]] || { echo 'Archivo ilegible.' >&2; exit 64; }
python3 - "$ruta_archivo_jsonl" <<'PYCODE'
import json, sys
cantidad_lineas = 0
def rechazar_constante(valor):
    raise ValueError("Constante no admitida en JSON")
try:
    with open(sys.argv[1], encoding="utf-8") as archivo:
        for cantidad_lineas, linea in enumerate(archivo, 1):
            try:
                json.loads(linea, parse_constant=rechazar_constante)
            except (ValueError, TypeError):
                print(f"JSON inválido en línea {cantidad_lineas}; no se muestra el contenido.", file=sys.stderr)
                sys.exit(1)
    print(f"Registros válidos: {cantidad_lineas}")
except (OSError, UnicodeError):
    print("No se pudo leer el archivo como UTF-8.", file=sys.stderr)
    sys.exit(2)
PYCODE
