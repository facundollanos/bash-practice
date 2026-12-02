#!/usr/bin/env bash
# Uso: bash 26-limitar-tamano-staged.sh REPOSITORIO [MAXIMO_BYTES]
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
directorio_repositorio="${1:?Indicá repositorio}"
maximo_bytes="${2:-5242880}"
[[ "$maximo_bytes" =~ ^[0-9]{1,10}$ ]] || { echo 'Límite inválido.' >&2; exit 64; }
maximo_bytes=$((10#$maximo_bytes))
(( maximo_bytes >= 1 && maximo_bytes <= 1073741824 )) || { echo 'Usá 1..1073741824 bytes.' >&2; exit 64; }
requerir git
git -C "$directorio_repositorio" rev-parse --git-dir >/dev/null
crear_reporte tamano-staged
# Analiza TODOS los blobs del índice, no solamente cambios; no sigue submódulos.
git -C "$directorio_repositorio" ls-files --stage -z > "$REPORTE/indice.nul"
cantidad_hallazgos=0
while IFS= read -r -d '' entrada_indice; do
    metadatos_indice="${entrada_indice%%$'\t'*}"
    ruta_indexada="${entrada_indice#*$'\t'}"
    read -r modo_archivo identificador_objeto etapa_conflicto <<< "$metadatos_indice"
    [[ "$modo_archivo" == 160000 ]] && continue
    tamano_objeto=$(git -C "$directorio_repositorio" cat-file -s "$identificador_objeto")
    if (( tamano_objeto > maximo_bytes )); then
        printf '%s bytes\t%q\n' "$tamano_objeto" "$ruta_indexada"
        cantidad_hallazgos=$((cantidad_hallazgos + 1))
    fi
done < "$REPORTE/indice.nul" > "$REPORTE/archivos-grandes.txt"
cat "$REPORTE/archivos-grandes.txt"
printf 'Entradas que exceden el límite: %s\n' "$cantidad_hallazgos"
if (( cantidad_hallazgos > 0 )); then exit 1; fi
