import json
from pathlib import Path

if __name__ == "__main__":
    eventos = [json.loads(linea) for linea in Path(__file__).with_name("eventos-sinteticos.jsonl").read_text().splitlines()]
    rechazados = [evento["event"]["id"] for evento in eventos if evento["event"]["action"] == "logging_schema_rejected" and evento["event"]["outcome"] == "failure"]
    if rechazados != ["log-2"]:
        raise SystemExit("Selección de eventos inesperada")
    print("Detección offline: log-2 indica rechazo de esquema, no filtración confirmada")
