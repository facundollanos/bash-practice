"""Solo decisiones locales sobre datos ficticios; no gestiona cuentas reales."""
from collections import Counter
from datetime import datetime, timezone
import json
from pathlib import Path
import sys
from app.permisos import IdentidadVerificada, autorizar

def main():
    carpeta = Path(sys.argv[1])
    propio = {"propietario":"ana", "organizacion":"equipo-a"}
    ajeno = {"propietario":"luis", "organizacion":"equipo-a"}
    otro_equipo = {"propietario":"ana", "organizacion":"equipo-b"}
    lector = IdentidadVerificada("ana", "equipo-a", "lector")
    editor = IdentidadVerificada("ana", "equipo-a", "editor")
    admin = IdentidadVerificada("ana", "equipo-a", "admin")
    casos = [(lector, "leer", propio), (lector, "leer", ajeno), (editor, "crear", None), (admin, "cambiar_roles", None), (admin, "borrar", otro_equipo), (editor, "borrar", ajeno)]
    conteos = Counter()
    with (carpeta / "eventos.jsonl").open("w") as salida:
        for indice, (identidad, accion, recurso) in enumerate(casos, 1):
            permitido, motivo = autorizar(identidad, accion, recurso)
            resultado = "allowed" if permitido else "denied"
            conteos[resultado] += 1
            # Solo acciones acotadas y motivos internos; sin usuario, organización o título.
            accion_etiqueta = accion if accion in {"leer", "crear", "borrar"} else "other"
            evento = {"@timestamp": datetime.now(timezone.utc).isoformat(), "event": {"id":f"acceso-{indice}", "action":"authorization_check", "outcome":"success" if permitido else "failure"}, "operation":accion_etiqueta, "reason":motivo, "message":"authorization_allowed" if permitido else "authorization_denied"}
            salida.write(json.dumps(evento) + "\n")
    (carpeta / "metricas.prom").write_text(
        "# HELP practica_authorization_cases Decisiones de esta simulacion finita\n"
        "# TYPE practica_authorization_cases gauge\n"
        f'practica_authorization_cases{{result="allowed"}} {conteos["allowed"]}\n'
        f'practica_authorization_cases{{result="denied"}} {conteos["denied"]}\n'
    )
    if conteos != {"allowed":2, "denied":4}:
        raise SystemExit("Resultado inesperado")
    print("Simulación: 2 decisiones permitidas y 4 denegadas. Sin cuentas reales ni cambios remotos.")

if __name__ == "__main__":
    main()
