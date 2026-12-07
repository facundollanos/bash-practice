"""Datos locales ficticios: no consulta ninguna base remota."""
from collections import Counter
from datetime import datetime, timezone
import json
from pathlib import Path
import sys
from app.busquedas import ConsultaRechazada, buscar_productos, crear_base_practica

def main():
    carpeta_reportes = Path(sys.argv[1])
    conexion = crear_base_practica()
    conteos = Counter()
    casos = [("Cuaderno", "nombre"), ("O'Reilly", "nombre"), ("' OR 1=1 --", "nombre"), ("Cuaderno", "no_permitido"), ("x" * 101, "nombre")]
    try:
        with (carpeta_reportes / "eventos.jsonl").open("w") as salida:
            for indice, (entrada, orden) in enumerate(casos, 1):
                motivo = "ninguno"
                try:
                    filas = buscar_productos(conexion, "ana", entrada, orden)
                    resultado = "matched" if filas else "empty"
                    outcome = "success"
                except ConsultaRechazada as error:
                    resultado, outcome, motivo = "rejected", "failure", str(error)
                conteos[resultado] += 1
                # No incluir SQL, entrada, usuario, productos ni excepciones de DB.
                evento = {"@timestamp": datetime.now(timezone.utc).isoformat(), "event": {"id": f"busqueda-{indice}", "action": "product_search", "outcome": outcome}, "result": resultado, "reason": motivo, "message": "search_validation_rejected" if resultado == "rejected" else "search_completed"}
                salida.write(json.dumps(evento) + "\n")
        with (carpeta_reportes / "metricas.prom").open("w") as metricas:
            metricas.write("# HELP practica_search_cases Cantidad de casos por resultado en una simulacion finita\n# TYPE practica_search_cases gauge\n")
            for resultado in ("matched", "empty", "rejected"):
                metricas.write(f'practica_search_cases{{result="{resultado}"}} {conteos[resultado]}\n')
        if dict(conteos) != {"matched": 2, "empty": 1, "rejected": 2}:
            raise SystemExit("Resultados inesperados")
        print("Simulación: 2 coincidencias, 1 búsqueda vacía y 2 rechazos de validación.")
    finally:
        conexion.close()

if __name__ == "__main__":
    main()
