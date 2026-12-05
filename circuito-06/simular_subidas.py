"""Casos inocuos y acotados; escribe evidencia solo en el directorio indicado."""
from collections import Counter
from datetime import datetime, timezone
import json
from pathlib import Path
import sys
from app.subidas import SubidaRechazada, guardar_subida

def main():
    carpeta_reportes = Path(sys.argv[1])
    carpeta_almacenamiento = carpeta_reportes / "almacenamiento"
    carpeta_almacenamiento.mkdir(mode=0o700)
    casos = [("ok.json", b'{"titulo":"Prueba"}'), ("../fuera.json", b'{}'), ("falso.json", b"no JSON"), ("otro.json", b'{"campo":"no permitido"}')]
    conteos = Counter()
    with (carpeta_reportes / "eventos.jsonl").open("w") as salida:
        for indice, (nombre, contenido) in enumerate(casos, 1):
            motivo = "ninguno"
            try:
                guardar_subida(carpeta_almacenamiento, nombre, contenido)
                resultado = "success"
            except SubidaRechazada as error:
                resultado, motivo = "failure", str(error)
            conteos[(resultado, motivo)] += 1
            evento = {"@timestamp": datetime.now(timezone.utc).isoformat(), "event": {"id": f"subida-{indice}", "action": "upload_validation", "outcome": resultado}, "reason": motivo, "message": "upload_rejected" if resultado == "failure" else "upload_accepted"}
            salida.write(json.dumps(evento) + "\n")
    with (carpeta_reportes / "metricas.prom").open("w") as metricas:
        metricas.write("# HELP practica_uploads_total Casos procesados por la simulacion\n# TYPE practica_uploads_total counter\n")
        for (resultado, motivo), cantidad in sorted(conteos.items()):
            metricas.write(f'practica_uploads_total{{result="{resultado}",reason="{motivo}"}} {cantidad}\n')
    if sum(conteos.values()) != 4 or sum(cantidad for (resultado, _), cantidad in conteos.items() if resultado == "failure") != 3:
        raise SystemExit("Resultados de simulación inesperados")
    print("Simulación: 1 aceptado y 3 rechazados; sin nombres ni contenido en logs.")

if __name__ == "__main__":
    main()
