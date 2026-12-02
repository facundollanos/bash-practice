#!/usr/bin/env bash
# Uso: bash 29-revisar-pod-json.sh POD_JSON
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
ruta_pod_json="${1:?Indicá un Pod Kubernetes en JSON}"
[[ -f "$ruta_pod_json" && -r "$ruta_pod_json" ]] || { echo 'Archivo ilegible.' >&2; exit 64; }
requerir python3
crear_reporte pod-json
codigo_revision=0
python3 - "$ruta_pod_json" > "$REPORTE/hallazgos.txt" <<'PYCODE' || codigo_revision=$?
import json, sys
try:
    with open(sys.argv[1]) as archivo:
        pod = json.load(archivo)
    if pod.get("kind") != "Pod":
        raise ValueError("Se requiere kind Pod, no Deployment ni List")
    especificacion = pod["spec"]
    contexto_pod = especificacion.get("securityContext", {})
    contenedores = especificacion.get("containers", []) + especificacion.get("initContainers", []) + especificacion.get("ephemeralContainers", [])
    if not contenedores:
        raise ValueError("No hay contenedores")
    hallazgos = []
    for contenedor in contenedores:
        nombre = contenedor["name"]
        contexto = contenedor.get("securityContext", {})
        no_root = contexto.get("runAsNonRoot", contexto_pod.get("runAsNonRoot"))
        if no_root is not True:
            hallazgos.append((nombre, "runAsNonRoot no es true"))
        for parametro in ("allowPrivilegeEscalation", "privileged"):
            valor = contexto.get(parametro, False if parametro == "privileged" else None)
            if valor is not False:
                hallazgos.append((nombre, parametro + " no es false"))
        if contexto.get("readOnlyRootFilesystem") is not True:
            hallazgos.append((nombre, "raíz escribible/no declarada"))
    for nombre, motivo in hallazgos:
        print(json.dumps({"contenedor": nombre, "revisar": motivo}, ensure_ascii=True))
    print(f"Coincidencias: {len(hallazgos)}")
    sys.exit(1 if hallazgos else 0)
except (OSError, ValueError, KeyError, TypeError, AttributeError):
    print("Pod JSON inválido o estructura no compatible.", file=sys.stderr)
    sys.exit(2)
PYCODE
cat "$REPORTE/hallazgos.txt"
printf '%s\n' "$codigo_revision" > "$REPORTE/codigo-salida.txt"
exit "$codigo_revision"
