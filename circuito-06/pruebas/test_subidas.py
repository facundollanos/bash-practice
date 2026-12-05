import json
from pathlib import Path
import stat
import tempfile
import unittest
from app.subidas import MAXIMO_BYTES, SubidaRechazada, guardar_subida, validar_subida

class PruebasSubidas(unittest.TestCase):
    def test_json_valido(self):
        self.assertEqual(validar_subida("informe.json", b'{"titulo":"Prueba"}'), {"titulo":"Prueba"})
    def test_nombres_rechazados(self):
        for nombre in ["../fuera.json", "/tmp/a.json", "a.php.json", "a.json:datos", "a\\b.json", "a.json\x00"]:
            with self.subTest(nombre=repr(nombre)), self.assertRaises(SubidaRechazada):
                validar_subida(nombre, b'{}')
    def test_tamano(self):
        with self.assertRaises(SubidaRechazada):
            validar_subida("a.json", b"x" * (MAXIMO_BYTES + 1))
    def test_extension_no_basta(self):
        with self.assertRaises(SubidaRechazada):
            validar_subida("a.json", b"esto no es JSON")
    def test_esquema_inesperado(self):
        with self.assertRaises(SubidaRechazada):
            validar_subida("a.json", b'{"titulo":"ok","admin":true}')
    def test_claves_duplicadas(self):
        with self.assertRaises(SubidaRechazada):
            validar_subida("a.json", b'{"titulo":"a","titulo":"b"}')
    def test_nombre_interno_y_permisos(self):
        with tempfile.TemporaryDirectory() as carpeta:
            nombre = guardar_subida(carpeta, "original.json", b'{"titulo":"Prueba"}')
            self.assertNotEqual(nombre, "original.json")
            ruta = Path(carpeta, nombre)
            self.assertEqual(stat.S_IMODE(ruta.stat().st_mode), 0o600)
            self.assertEqual(json.loads(ruta.read_text()), {"titulo":"Prueba"})
    def test_rechazo_no_guarda_archivo(self):
        with tempfile.TemporaryDirectory() as carpeta:
            with self.assertRaises(SubidaRechazada):
                guardar_subida(carpeta, "../a.json", b'{}')
            self.assertEqual(list(Path(carpeta).iterdir()), [])
    def test_no_usa_directorio_enlace(self):
        with tempfile.TemporaryDirectory() as carpeta:
            destino = Path(carpeta, "destino"); destino.mkdir()
            enlace = Path(carpeta, "enlace"); enlace.symlink_to(destino)
            with self.assertRaises(ValueError):
                guardar_subida(enlace, "a.json", b'{"titulo":"Prueba"}')

if __name__ == "__main__":
    unittest.main()
