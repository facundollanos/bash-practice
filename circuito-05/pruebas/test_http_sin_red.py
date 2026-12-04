"""Prueba del handler con socket simulado; no abre puertos."""
import contextlib
import io
import unittest
from app.servidor import crear_handler

class SocketSimulado:
    def __init__(self, peticion):
        self.entrada = io.BytesIO(peticion)
        self.salida = b""
    def makefile(self, modo, *args):
        return self.entrada
    def sendall(self, contenido):
        self.salida += bytes(contenido)

class MetricasSimuladas:
    def __init__(self):
        self.registros = []
    def registrar(self, *argumentos):
        self.registros.append(argumentos)
    def exportar(self):
        return b"prueba 1\n", "text/plain"

class PruebasHandler(unittest.TestCase):
    def ejecutar_peticion(self, ruta):
        conexion = SocketSimulado(f"GET {ruta} HTTP/1.0\r\nHost: localhost\r\n\r\n".encode())
        metricas = MetricasSimuladas()
        log = io.StringIO()
        with contextlib.redirect_stdout(log):
            crear_handler(metricas)(conexion, ("127.0.0.1", 1), object())
        return conexion.salida, metricas.registros, log.getvalue()
    def test_500_instrumentado(self):
        respuesta, registros, log = self.ejecutar_peticion("/fail")
        self.assertIn(b"500", respuesta.split(b"\r\n")[0])
        self.assertEqual(registros[0][:2], ("/fail", 500))
        self.assertIn('"outcome": "failure"', log)
    def test_url_cruda_no_en_log(self):
        respuesta, registros, log = self.ejecutar_peticion("/privado/123?token=CANARIO")
        self.assertEqual(registros[0][0], "other")
        self.assertNotIn("CANARIO", log)
        self.assertNotIn("privado", log)
    def test_metrics_no_se_cuenta_como_peticion_negocio(self):
        respuesta, registros, log = self.ejecutar_peticion("/metrics")
        self.assertIn(b"prueba 1", respuesta)
        self.assertEqual(registros, [])
        self.assertEqual(log, "")
