#!/usr/bin/env bash
# Uso: bash 24-revisar-contenedor.sh CONTENEDOR
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
nombre_contenedor="${1:?Indicá nombre o ID de un contenedor existente}"
[[ "$nombre_contenedor" != -* ]] || { echo 'Nombre inválido.' >&2; exit 64; }
requerir docker
requerir python3
crear_reporte contenedor
# inspect puede contener variables secretas: archivo privado; no imprimir JSON crudo.
docker container inspect "$nombre_contenedor" > "$REPORTE/inspect.json"
codigo_revision=0
python3 - "$REPORTE/inspect.json" > "$REPORTE/hallazgos.txt" <<'PYCODE' || codigo_revision=$?
import json
import sys
try:
    contenedor = json.load(open(sys.argv[1]))[0]
    configuracion_host = contenedor["HostConfig"]
    usuario = contenedor["Config"].get("User", "").split(":")[0]
    hallazgos = []
    if configuracion_host.get("Privileged"):
        hallazgos.append("Modo privileged activado")
    if not configuracion_host.get("ReadonlyRootfs"):
        hallazgos.append("Filesystem raíz no marcado como solo lectura")
    if usuario in ("", "0", "root"):
        hallazgos.append("Usuario configurado root o no explícito")
    if configuracion_host.get("NetworkMode") == "host":
        hallazgos.append("Comparte red del host")
    if any(montaje.get("Source") in ("/var/run/docker.sock", "/run/docker.sock") for montaje in contenedor.get("Mounts", [])):
        hallazgos.append("Socket Docker montado")
    print("\n".join(hallazgos) if hallazgos else "Sin coincidencias bajo esta política limitada")
    sys.exit(1 if hallazgos else 0)
except (OSError, ValueError, KeyError, IndexError, TypeError) as error:
    print(f"No se pudo interpretar inspect: {error}", file=sys.stderr)
    sys.exit(2)
PYCODE
cat "$REPORTE/hallazgos.txt"
printf '%s\n' "$codigo_revision" > "$REPORTE/codigo-salida.txt"
exit "$codigo_revision"
