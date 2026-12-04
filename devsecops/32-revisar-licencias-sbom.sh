#!/usr/bin/env bash
# Uso: bash 32-revisar-licencias-sbom.sh SBOM_CYCLONEDX_JSON
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/comun.bash"
ruta_sbom="${1:?Indicá un SBOM CycloneDX JSON}"
[[ -f "$ruta_sbom" && -r "$ruta_sbom" ]] || { echo 'SBOM ilegible.' >&2; exit 64; }
requerir python3
crear_reporte licencias-sbom
codigo_revision=0
python3 - "$ruta_sbom" > "$REPORTE/licencias.json" <<'PYCODE' || codigo_revision=$?
import json, sys
try:
    with open(sys.argv[1]) as archivo:
        sbom = json.load(archivo)
    if sbom.get("bomFormat") != "CycloneDX":
        raise ValueError("Se requiere CycloneDX")
    componentes_raiz = sbom.get("components", [])
    if not componentes_raiz:
        raise ValueError("Sin componentes: cobertura insuficiente")
    componentes_pendientes = list(componentes_raiz)
    resultados = []
    faltantes = 0
    while componentes_pendientes:
        componente = componentes_pendientes.pop()
        componentes_pendientes.extend(componente.get("components", []))
        licencias = componente.get("licenses", [])
        declaradas = [licencia for licencia in licencias if licencia.get("expression") or licencia.get("license", {}).get("id") or licencia.get("license", {}).get("name")]
        faltantes += not bool(declaradas)
        resultados.append({"nombre": componente.get("name"), "version": componente.get("version"), "licencias_declaradas": declaradas})
    print(json.dumps({"componentes": resultados, "sin_licencia_declarada": faltantes}, indent=2, ensure_ascii=True))
    sys.exit(1 if faltantes else 0)
except (OSError, ValueError, KeyError, TypeError, AttributeError):
    print("SBOM no compatible.", file=sys.stderr)
    sys.exit(2)
PYCODE
printf '%s\n' "$codigo_revision" > "$REPORTE/codigo-salida.txt"
printf 'Revisión: %s. Es inventario, no aprobación legal de licencias.\n' "$codigo_revision"
exit "$codigo_revision"
