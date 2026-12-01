#!/usr/bin/env bash
# Uso: bash 23-validar-variables-entorno.sh APP_ENV API_URL
set -euo pipefail
(( $# > 0 )) || { echo 'Indicá nombres de variables obligatorias.' >&2; exit 64; }
cantidad_faltantes=0
for nombre_variable in "$@"; do
    [[ "$nombre_variable" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]] || { echo 'Nombre de variable inválido.' >&2; exit 64; }
    # Expansión indirecta: leer la variable por su nombre, sin eval ni imprimir valor.
    if [[ -z "${!nombre_variable:-}" ]]; then
        printf 'FALTA O VACÍA: %s\n' "$nombre_variable" >&2
        cantidad_faltantes=$((cantidad_faltantes + 1))
    else
        printf 'DEFINIDA: %s\n' "$nombre_variable"
    fi
done
if (( cantidad_faltantes > 0 )); then exit 1; fi
