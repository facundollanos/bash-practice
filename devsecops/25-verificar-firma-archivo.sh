#!/usr/bin/env bash
# Uso: bash 25-verificar-firma-archivo.sh CLAVE_PUBLICA FIRMA ARCHIVO
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
ruta_clave_publica="${1:?Indicá clave pública PEM confiable}"
ruta_firma="${2:?Indicá firma binaria separada}"
ruta_archivo="${3:?Indicá archivo firmado}"
for ruta_entrada in "$ruta_clave_publica" "$ruta_firma" "$ruta_archivo"; do
    [[ -f "$ruta_entrada" && -r "$ruta_entrada" ]] || { echo 'Entrada ilegible.' >&2; exit 64; }
done
requerir openssl
crear_reporte firma-archivo
codigo_verificacion=0
# Firma RSA/ECDSA con SHA256 compatible con openssl dgst, no certificados ni GPG.
openssl dgst -sha256 -verify "$ruta_clave_publica" -signature "$ruta_firma" \
    "$ruta_archivo" > "$REPORTE/verificacion.txt" 2> "$REPORTE/errores.txt" || codigo_verificacion=$?
cat "$REPORTE/verificacion.txt"
printf '%s\n' "$codigo_verificacion" > "$REPORTE/codigo-salida.txt"
exit "$codigo_verificacion"
