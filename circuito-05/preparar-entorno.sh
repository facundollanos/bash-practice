#!/usr/bin/env bash
set -euo pipefail
umask 077
directorio_circuito=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
command -v openssl >/dev/null || { echo 'Falta openssl.' >&2; exit 127; }
contrasena_grafana=$(openssl rand -hex 24)
# No sobrescribir ni imprimir el valor.
(set -o noclobber; printf 'GRAFANA_ADMIN_PASSWORD=%s\n' "$contrasena_grafana" > "$directorio_circuito/.env")
echo 'Se creó .env privado para Grafana; no subir a Git.'
