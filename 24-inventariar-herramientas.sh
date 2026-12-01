#!/usr/bin/env bash
# Uso: bash 24-inventariar-herramientas.sh git curl docker python3
set -euo pipefail
(( $# > 0 )) || { echo 'Indicá nombres de herramientas.' >&2; exit 64; }
cantidad_ausentes=0
printf 'HERRAMIENTA\tTIPO\tUBICACION_ESCAPADA\n'
for nombre_herramienta in "$@"; do
    [[ "$nombre_herramienta" =~ ^[a-zA-Z0-9_.+-]+$ && "$nombre_herramienta" != -* ]] || {
        echo 'Usá nombres simples, no rutas ni opciones.' >&2; exit 64;
    }
    if tipo_herramienta=$(type -t -- "$nombre_herramienta"); then
        ubicacion_herramienta=$(command -v -- "$nombre_herramienta")
        printf '%s\t%s\t%q\n' "$nombre_herramienta" "$tipo_herramienta" "$ubicacion_herramienta"
    else
        printf '%s\tAUSENTE\t-\n' "$nombre_herramienta"
        cantidad_ausentes=$((cantidad_ausentes + 1))
    fi
done
# No ejecuta las herramientas: no comprueba versión ni salud del servicio.
if (( cantidad_ausentes > 0 )); then exit 1; fi
