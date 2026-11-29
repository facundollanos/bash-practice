#!/usr/bin/env bash
# Uso: bash 01-resumir-cloudwatch.sh GRUPO REGION [MINUTOS] [MAX_EVENTOS]
set -euo pipefail
umask 077
nombre_grupo_logs="${1:?Indicá grupo CloudWatch Logs}"
region_aws="${2:?Indicá región AWS}"
minutos_consulta="${3:-30}"
maximo_eventos="${4:-1000}"
[[ "$minutos_consulta" =~ ^[0-9]{1,4}$ && "$maximo_eventos" =~ ^[0-9]{1,5}$ ]] || { echo 'Límites inválidos.' >&2; exit 64; }
minutos_consulta=$((10#$minutos_consulta))
maximo_eventos=$((10#$maximo_eventos))
(( minutos_consulta >= 1 && minutos_consulta <= 1440 && maximo_eventos >= 1 && maximo_eventos <= 10000 )) || { echo 'Usá 1..1440 minutos y 1..10000 eventos.' >&2; exit 64; }
for herramienta_requerida in aws python3; do
    command -v "$herramienta_requerida" >/dev/null || { printf 'Falta %s\n' "$herramienta_requerida" >&2; exit 127; }
done
directorio_base_reportes="${REPORT_DIR:-./reportes-cloudwatch}"
mkdir -p -- "$directorio_base_reportes"
directorio_reporte=$(mktemp -d "$directorio_base_reportes/consulta-XXXXXX")
tiempo_fin_milisegundos=$(date +%s000)
tiempo_inicio_milisegundos=$((tiempo_fin_milisegundos - minutos_consulta * 60000))
printf 'Grupo: %s\nRegión: %s\nInicio ms: %s\nFin ms: %s\nMáximo eventos: %s\n' \
    "$nombre_grupo_logs" "$region_aws" "$tiempo_inicio_milisegundos" "$tiempo_fin_milisegundos" "$maximo_eventos" > "$directorio_reporte/consulta.txt"
# Usa credenciales ya configuradas, incluido AWS_PROFILE si está definido.
# AWS CLI pagina hasta el máximo: NO usar --no-paginate.
codigo_consulta=0
aws logs filter-log-events --log-group-name "$nombre_grupo_logs" \
    --region "$region_aws" --start-time "$tiempo_inicio_milisegundos" \
    --end-time "$tiempo_fin_milisegundos" --max-items "$maximo_eventos" \
    --output json --no-cli-pager --cli-connect-timeout 5 --cli-read-timeout 30 \
    > "$directorio_reporte/eventos.json" 2> "$directorio_reporte/errores.txt" || codigo_consulta=$?
if (( codigo_consulta != 0 )); then
    printf 'Falló AWS CLI (código %s). Revisá %s/errores.txt\n' "$codigo_consulta" "$directorio_reporte" >&2
    exit "$codigo_consulta"
fi
codigo_resumen=0
python3 - "$directorio_reporte" <<'PYCODE' || codigo_resumen=$?
import json
import re
import sys
from pathlib import Path

carpeta_reporte = Path(sys.argv[1])
try:
    respuesta = json.loads((carpeta_reporte / "eventos.json").read_text())
    eventos = respuesta["events"]
    if not isinstance(eventos, list):
        raise ValueError("events no es una lista")
    conteos = {"error_fatal": 0, "warning": 0, "info": 0}
    with (carpeta_reporte / "mensajes.jsonl").open("w") as salida:
        for evento in eventos:
            mensaje = evento["message"]
            salida.write(json.dumps({"timestamp": evento.get("timestamp"), "message": mensaje}, ensure_ascii=True) + "\n")
            for categoria, patron in [("error_fatal", r"\b(error|fatal)\b"), ("warning", r"\b(warn|warning)\b"), ("info", r"\binfo\b")]:
                conteos[categoria] += bool(re.search(patron, mensaje, re.I))
    parcial = bool(respuesta.get("NextToken") or respuesta.get("nextToken"))
    resumen = {"eventos_descargados": len(eventos), "resultado_parcial": parcial, "eventos_por_palabra": conteos}
    (carpeta_reporte / "resumen.json").write_text(json.dumps(resumen, indent=2) + "\n")
    print(json.dumps(resumen, indent=2))
    # Un resultado parcial no debe parecer un análisis completo.
    sys.exit(3 if parcial else 0)
except (OSError, ValueError, KeyError, TypeError) as error:
    print(f"No se pudo generar el resumen: {error}", file=sys.stderr)
    sys.exit(2)
PYCODE
printf 'Reportes privados: %s\n' "$directorio_reporte"
exit "$codigo_resumen"
