"""Rutas de laboratorio: sin persistencia ni credenciales."""
from urllib.parse import urlsplit

def resolver_peticion(destino):
    ruta = urlsplit(destino).path
    if ruta == "/health":
        return 200, {"status": "ok"}, "/health"
    if ruta == "/work":
        return 200, {"resultado": "trabajo simulado"}, "/work"
    if ruta == "/fail":
        return 500, {"error": "fallo intencional de laboratorio"}, "/fail"
    # No usar rutas/IDs arbitrarios como labels: cardinalidad acotada.
    return 404, {"error": "no encontrado"}, "other"
