"""Sirve un archivo fijo de métricas de práctica; no expone usuarios ni permisos reales."""
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import sys

if __name__ == "__main__":
    ruta_metricas = Path(sys.argv[1]).resolve(strict=True)
    if not ruta_metricas.is_file():
        raise SystemExit("Se requiere un archivo de métricas")
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path != "/metrics":
                self.send_error(404)
                return
            contenido = ruta_metricas.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; version=0.0.4; charset=utf-8")
            self.send_header("Content-Length", str(len(contenido)))
            self.end_headers()
            self.wfile.write(contenido)
        def log_message(self, *args):
            pass
    HTTPServer(("127.0.0.1", 8019), Handler).serve_forever()
