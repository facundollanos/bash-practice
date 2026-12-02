import json
import unittest
from app.logging_seguro import construir_evento

class PruebasLogging(unittest.TestCase):
    def test_evento_valido(self):
        evento = json.loads(construir_evento({"accion": "login", "resultado": "success", "duracion_ms": 10}))
        self.assertEqual(evento["duracion_ms"], 10)
    def test_campos_sensibles_descartados(self):
        salida = construir_evento({"accion": "login", "resultado": "failure", "password": "CANARIO_NO_REAL", "headers": {"Authorization": "CANARIO_NO_REAL"}})
        self.assertNotIn("CANARIO_NO_REAL", salida)
        self.assertNotIn("password", salida)
    def test_accion_de_texto_libre_rechazada(self):
        with self.assertRaises(ValueError):
            construir_evento({"accion": "token=CANARIO_NO_REAL", "resultado": "success"})
    def test_resultado_invalido(self):
        with self.assertRaises(ValueError):
            construir_evento({"accion": "login", "resultado": "CANARIO_NO_REAL"})
    def test_duracion_booleana_rechazada(self):
        with self.assertRaises(ValueError):
            construir_evento({"accion": "login", "resultado": "success", "duracion_ms": True})
    def test_salto_de_linea_no_admitido(self):
        with self.assertRaises(ValueError):
            construir_evento({"accion": "login\nforjado", "resultado": "success"})

if __name__ == "__main__":
    unittest.main()
