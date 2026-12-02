import json
from pathlib import Path

if __name__ == "__main__":
    eventos = [json.loads(linea) for linea in Path(__file__).with_name("eventos-sinteticos.jsonl").read_text().splitlines()]
    fallos = [evento["event"]["id"] for evento in eventos if evento["event"]["action"] == "release_verification" and evento["event"]["outcome"] == "failure"]
    if fallos != ["release-2"]:
        raise SystemExit("Selección de eventos inesperada")
    print("Detección offline: release-2 requiere investigación")
