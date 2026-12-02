#!/usr/bin/env bash
# Uso: bash 28-revisar-redireccion-https.sh https://tu-web.example
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
url_origen="${1:?Indicá URL HTTPS}"
[[ "$url_origen" == https://?* ]] || { echo 'Se requiere HTTPS.' >&2; exit 64; }
requerir curl
requerir python3
crear_reporte redireccion
# No sigue el destino: comprueba exclusivamente el primer salto.
curl -sS --connect-timeout 5 --max-time 15 --output /dev/null \
    --write-out '%{http_code}\n%{redirect_url}\n' "$url_origen" > "$REPORTE/respuesta.txt"
codigo_revision=0
python3 - "$REPORTE/respuesta.txt" <<'PYCODE' || codigo_revision=$?
import sys
from pathlib import Path
from urllib.parse import urlsplit
lineas = Path(sys.argv[1]).read_text().splitlines()
codigo_http = lineas[0] if lineas else ""
if codigo_http not in {"301", "302", "303", "307", "308"}:
    print("No se observó un redirect HTTP esperado; revisión inconclusa.")
    sys.exit(2)
url_destino = lineas[1] if len(lineas) > 1 else ""
try:
    esquema_destino = urlsplit(url_destino).scheme.lower()
except ValueError:
    esquema_destino = ""
if esquema_destino != "https":
    print("REVISAR: el primer salto no lleva a una URL HTTPS válida.")
    sys.exit(1)
print("Primer salto HTTPS; no evalúa saltos posteriores ni confianza del destino.")
PYCODE
printf '%s\n' "$codigo_revision" > "$REPORTE/codigo-salida.txt"
exit "$codigo_revision"
