#!/usr/bin/env bash
# Uso: bash 28-resumir-extensiones.sh DIRECTORIO
set -euo pipefail
directorio_objetivo="${1:?Indicá un directorio}"
[[ -d "$directorio_objetivo" ]] || { echo 'Directorio inexistente.' >&2; exit 64; }
# Python facilita nombres con espacios/saltos de línea y la agregación de bytes.
python3 - "$directorio_objetivo" <<'PYCODE'
import json
import os
import sys
from collections import defaultdict
from pathlib import Path

resumen_extensiones = defaultdict(lambda: {"archivos": 0, "bytes": 0})
def informar_error(error):
    raise error
try:
    for directorio_actual, _, nombres_archivos in os.walk(sys.argv[1], followlinks=False, onerror=informar_error):
        for nombre_archivo in nombres_archivos:
            ruta_archivo = Path(directorio_actual, nombre_archivo)
            if ruta_archivo.is_symlink() or not ruta_archivo.is_file():
                continue
            extension = ruta_archivo.suffix.lower() or "(sin extensión)"
            resumen_extensiones[extension]["archivos"] += 1
            resumen_extensiones[extension]["bytes"] += ruta_archivo.stat().st_size
    print(json.dumps(dict(sorted(resumen_extensiones.items())), ensure_ascii=True, indent=2))
except OSError as error:
    print(f"Inventario incompleto: {error}", file=sys.stderr)
    sys.exit(1)
PYCODE
