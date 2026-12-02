#!/usr/bin/env bash
# Uso: bash 29-listar-archivos-grandes.sh DIRECTORIO [MINIMO_BYTES]
set -euo pipefail
directorio_objetivo="${1:?Indicá directorio}"
minimo_bytes="${2:-10485760}"
[[ -d "$directorio_objetivo" && "$minimo_bytes" =~ ^[0-9]{1,12}$ ]] || { echo 'Directorio o límite inválidos.' >&2; exit 64; }
minimo_bytes=$((10#$minimo_bytes))
python3 - "$directorio_objetivo" "$minimo_bytes" <<'PYCODE'
import json, os, sys
from pathlib import Path
resultados = []
def fallar(error):
    raise error
try:
    for directorio_actual, _, nombres_archivos in os.walk(sys.argv[1], followlinks=False, onerror=fallar):
        for nombre_archivo in nombres_archivos:
            ruta_archivo = Path(directorio_actual, nombre_archivo)
            if ruta_archivo.is_symlink() or not ruta_archivo.is_file():
                continue
            tamano_bytes = ruta_archivo.stat().st_size
            if tamano_bytes >= int(sys.argv[2]):
                resultados.append({"ruta": str(ruta_archivo), "bytes": tamano_bytes})
    print(json.dumps(sorted(resultados, key=lambda dato: (-dato["bytes"], dato["ruta"])), ensure_ascii=True, indent=2))
except OSError as error:
    print(f"Listado incompleto: {error}", file=sys.stderr)
    sys.exit(1)
PYCODE
