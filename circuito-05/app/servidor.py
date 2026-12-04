import json
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit
from app.dominio import resolver_peticion

class MetricasHTTP:
    def __init__(self):
        from prometheus_client import CollectorRegistry, Counter, Histogram
        self.registro = CollectorRegistry()
        self.peticiones = Counter("app_http_requests_total", "Peticiones respondidas", ["route", "status"], registry=self.registro)
        self.duracion = Histogram("app_http_request_duration_seconds", "Duración de peticiones", ["route"], buckets=(0.01, 0.05, 0.1, 0.25, 0.5, 1, 2), registry=self.registro)
        # Inicializar series conocidas evita ausencia antes de la primera petición.
        for ruta, codigo in [("/health", "200"), ("/work", "200"), ("/fail", "500"), ("other", "404")]:
            self.peticiones.labels(route=ruta, status=codigo)
            self.duracion.labels(route=ruta)

    def registrar(self, ruta, codigo, duracion_segundos):
        self.peticiones.labels(route=ruta, status=str(codigo)).inc()
        self.duracion.labels(route=ruta).observe(duracion_segundos)

    def exportar(self):
        from prometheus_client import CONTENT_TYPE_LATEST, generate_latest
        return generate_latest(self.registro), CONTENT_TYPE_LATEST


def crear_handler(metricas):
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            if urlsplit(self.path).path == "/metrics":
                contenido, tipo = metricas.exportar()
                self.send_response(200)
                self.send_header("Content-Type", tipo)
                self.send_header("Content-Length", str(len(contenido)))
                self.end_headers()
                self.wfile.write(contenido)
                return
            inicio = time.perf_counter()
            codigo, respuesta, ruta_normalizada = resolver_peticion(self.path)
            if ruta_normalizada == "/work":
                time.sleep(0.05)
            contenido = json.dumps(respuesta).encode()
            self.send_response(codigo)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(contenido)))
            self.end_headers()
            self.wfile.write(contenido)
            metricas.registrar(ruta_normalizada, codigo, time.perf_counter() - inicio)
            # No copiar URL cruda, query, cabeceras ni body al log.
            print(json.dumps({"event": {"action": "http_response", "outcome": "failure" if codigo >= 500 else "success"}, "http": {"response": {"status_code": codigo}}, "route": ruta_normalizada}), flush=True)

        def log_message(self, formato, *argumentos):
            pass  # Evita log por defecto con URL cruda.
    return Handler

if __name__ == "__main__":
    servidor = ThreadingHTTPServer(("0.0.0.0", 8000), crear_handler(MetricasHTTP()))
    servidor.serve_forever()
