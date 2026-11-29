#!/usr/bin/env bash
# Uso: bash 19-inspeccionar-tar.sh ARCHIVO_TAR_O_TAR_GZ
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
ruta_archivo_tar="${1:?Indicá un TAR para inspeccionar sin extraer}"
[[ -f "$ruta_archivo_tar" && -r "$ruta_archivo_tar" ]] || { echo 'TAR ilegible.' >&2; exit 64; }
requerir python3
crear_reporte inspeccion-tar
codigo_inspeccion=0
# Python interpreta metadatos TAR; Bash coordina argumentos y reportes.
python3 - "$ruta_archivo_tar" > "$REPORTE/inspeccion.txt" 2> "$REPORTE/errores.txt" <<'PYCODE' || codigo_inspeccion=$?
import sys
import tarfile
from pathlib import PurePosixPath

cantidad_hallazgos = 0
cantidad_entradas = 0
tamano_total_declarado = 0
try:
    with tarfile.open(sys.argv[1], mode="r|*") as archivo_tar:
        for entrada_tar in archivo_tar:
            cantidad_entradas += 1
            tamano_total_declarado += entrada_tar.size
            if cantidad_entradas > 10000 or tamano_total_declarado > 1024**3:
                print("REVISAR: se excedió el límite de 10000 entradas o 1 GiB declarado.")
                sys.exit(1)
            ruta_entrada = PurePosixPath(entrada_tar.name)
            motivos_revision = []
            if ruta_entrada.is_absolute() or ".." in ruta_entrada.parts:
                motivos_revision.append("ruta absoluta o con ..")
            if "\\" in entrada_tar.name or ":" in entrada_tar.name:
                motivos_revision.append("ruta no admitida por esta política portable")
            if not (entrada_tar.isfile() or entrada_tar.isdir()):
                motivos_revision.append("enlace o tipo especial")
            if entrada_tar.mode & 0o6000:
                motivos_revision.append("bits SUID/SGID")
            if motivos_revision:
                cantidad_hallazgos += 1
                print(f"REVISAR {entrada_tar.name!r}: {', '.join(motivos_revision)}")
except (tarfile.TarError, OSError, ValueError) as error_lectura:
    print(f"No se pudo completar la inspección: {error_lectura}", file=sys.stderr)
    sys.exit(2)
print(f"Entradas: {cantidad_entradas}; hallazgos: {cantidad_hallazgos}")
sys.exit(1 if cantidad_hallazgos else 0)
PYCODE
cat "$REPORTE/inspeccion.txt"
cat "$REPORTE/errores.txt" >&2
printf '%s\n' "$codigo_inspeccion" > "$REPORTE/codigo-salida.txt"
exit "$codigo_inspeccion"
