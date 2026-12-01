"""Ejercicio offline de una lista de origen esperado, no motor SIEM."""
import json
from pathlib import Path

def es_acceso_para_revisar(evento):
    return (
        "authentication" in evento.get("event", {}).get("category", [])
        and evento.get("event", {}).get("outcome") == "success"
        and evento.get("user", {}).get("name") == "operador"
        and bool(evento.get("source", {}).get("ip"))
        and evento["source"]["ip"] != "192.0.2.10"
    )

def main():
    archivo_eventos = Path(__file__).with_name("eventos-sinteticos.jsonl")
    eventos = [json.loads(linea) for linea in archivo_eventos.read_text().splitlines() if linea]
    encontrados = [evento["event"]["id"] for evento in eventos if es_acceso_para_revisar(evento)]
    if encontrados != ["prueba-2"]:
        raise SystemExit(f"Resultado inesperado: {encontrados}")
    print("Detección offline: únicamente prueba-2 merece revisión; no demuestra un ataque.")

if __name__ == "__main__":
    main()
