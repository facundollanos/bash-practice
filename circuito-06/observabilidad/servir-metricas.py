"""Sirve SOLO un archivo de métricas, sin explorar directorios ni aceptar uploads."""
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import sys

if __name__ == "__main__":
    archivo_metricas = Path(sys.argv[1]).resolve(strict=True)
    if not archivo_metricas.is_file():
        raise SystemExit("Se requiere archivo de métricas")
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path != "/metrics":
                self.send_error(404)
                return
            contenido = archivo_metricas.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; version=0.0.4; charset=utf-8")
            self.send_header("Content-Length", str(len(contenido)))
            self.end_headers()
            self.wfile.write(contenido)
        def log_message(self, *argumentos):
            pass
    HTTPServer(("127.0.0.1", 8016), Handler).serve_forever()
