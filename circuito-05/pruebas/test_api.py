import importlib.util
import unittest
from app.dominio import resolver_peticion
from app.servidor import MetricasHTTP

class PruebasDominio(unittest.TestCase):
    def test_salud(self):
        self.assertEqual(resolver_peticion("/health")[0], 200)
    def test_trabajo(self):
        self.assertEqual(resolver_peticion("/work")[0], 200)
    def test_error_intencional(self):
        self.assertEqual(resolver_peticion("/fail")[0], 500)
    def test_ruta_no_controlada(self):
        self.assertEqual(resolver_peticion("/usuarios/123?token=CANARIO")[2], "other")
    def test_query_no_es_label(self):
        self.assertEqual(resolver_peticion("/work?token=CANARIO")[2], "/work")

@unittest.skipUnless(importlib.util.find_spec("prometheus_client"), "Instalar requirements.txt para probar métricas reales")
class PruebasMetricas(unittest.TestCase):
    def test_contador_incrementa(self):
        metricas = MetricasHTTP()
        metricas.registrar("/work", 200, 0.05)
        valor = metricas.registro.get_sample_value("app_http_requests_total", {"route": "/work", "status": "200"})
        self.assertEqual(valor, 1)
    def test_histograma_cuenta(self):
        metricas = MetricasHTTP()
        metricas.registrar("/fail", 500, 0.1)
        valor = metricas.registro.get_sample_value("app_http_request_duration_seconds_count", {"route": "/fail"})
        self.assertEqual(valor, 1)

if __name__ == "__main__":
    unittest.main()
