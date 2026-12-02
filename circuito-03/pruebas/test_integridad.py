import hashlib
from pathlib import Path
import tempfile
import unittest
from app.integridad import verificar_release

class PruebasRelease(unittest.TestCase):
    def setUp(self):
        self.temporal = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporal.cleanup)
        self.raiz = Path(self.temporal.name)
        (self.raiz / "app.txt").write_bytes(b"version confiable")
        self.manifiesto = {"app.txt": hashlib.sha256(b"version confiable").hexdigest()}
    def test_archivo_original(self):
        self.assertTrue(verificar_release(self.raiz, self.manifiesto))
    def test_archivo_modificado(self):
        (self.raiz / "app.txt").write_bytes(b"modificado")
        with self.assertRaises(ValueError):
            verificar_release(self.raiz, self.manifiesto)
    def test_ruta_ascendente(self):
        with self.assertRaises(ValueError):
            verificar_release(self.raiz, {"../afuera": "0" * 64})
    def test_manifiesto_vacio(self):
        with self.assertRaises(ValueError):
            verificar_release(self.raiz, {})
    def test_archivo_ausente(self):
        with self.assertRaises(FileNotFoundError):
            verificar_release(self.raiz, {"ausente": "0" * 64})

if __name__ == "__main__":
    unittest.main()
