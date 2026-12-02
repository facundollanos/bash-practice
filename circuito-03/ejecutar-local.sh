#!/usr/bin/env bash
# Pruebas y firma de un manifiesto de texto con claves efímeras de laboratorio.
set -euo pipefail
umask 077
directorio_circuito=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
for herramienta_requerida in python3 openssl; do
    command -v "$herramienta_requerida" >/dev/null || { printf 'Falta %s\n' "$herramienta_requerida" >&2; exit 127; }
done
cd -- "$directorio_circuito"
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s pruebas -v
directorio_temporal=$(mktemp -d)
trap 'rm -rf -- "$directorio_temporal"' EXIT
printf 'app.txt: hash de ejemplo para practicar la firma\n' > "$directorio_temporal/manifiesto.txt"
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 \
    -out "$directorio_temporal/privada.pem" 2> "$directorio_temporal/generacion.log"
openssl pkey -in "$directorio_temporal/privada.pem" -pubout \
    -out "$directorio_temporal/publica.pem" 2> "$directorio_temporal/publica.log"
openssl dgst -sha256 -sign "$directorio_temporal/privada.pem" \
    -out "$directorio_temporal/firma.bin" "$directorio_temporal/manifiesto.txt"
openssl dgst -sha256 -verify "$directorio_temporal/publica.pem" \
    -signature "$directorio_temporal/firma.bin" "$directorio_temporal/manifiesto.txt"
printf 'alteracion de prueba\n' >> "$directorio_temporal/manifiesto.txt"
if openssl dgst -sha256 -verify "$directorio_temporal/publica.pem" \
    -signature "$directorio_temporal/firma.bin" "$directorio_temporal/manifiesto.txt" \
    > "$directorio_temporal/alteracion.log" 2>&1; then
    echo 'ERROR: la alteración no se detectó.' >&2
    exit 1
fi
python3 validar_eventos.py
printf 'OK: se detectó la alteración; claves temporales eliminadas al salir.\n'
