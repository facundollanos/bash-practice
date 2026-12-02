#!/usr/bin/env bash
# Uso: bash 27-validar-estructura-csv.sh ARCHIVO_CSV
set -euo pipefail
ruta_archivo_csv="${1:?Indicá CSV con encabezado y separador coma}"
[[ -f "$ruta_archivo_csv" && -r "$ruta_archivo_csv" ]] || { echo 'CSV ilegible.' >&2; exit 64; }
python3 - "$ruta_archivo_csv" <<'PYCODE'
import csv
import sys

try:
    with open(sys.argv[1], encoding="utf-8-sig", newline="") as archivo_csv:
        lector_csv = csv.reader(archivo_csv, strict=True)
        encabezado = next(lector_csv, None)
        if not encabezado or any(not nombre.strip() for nombre in encabezado):
            raise ValueError("Encabezado ausente o con columnas vacías")
        if len(encabezado) != len(set(encabezado)):
            raise ValueError("Encabezados duplicados")
        cantidad_registros = 0
        for numero_registro, registro in enumerate(lector_csv, start=2):
            if len(registro) != len(encabezado):
                raise ValueError(f"Registro {numero_registro}: cantidad de columnas inesperada")
            cantidad_registros += 1
        print(f"Columnas: {len(encabezado)}; registros válidos: {cantidad_registros}")
except (OSError, UnicodeError, csv.Error, ValueError) as error:
    print(f"CSV inválido: {error}", file=sys.stderr)
    sys.exit(1)
PYCODE
