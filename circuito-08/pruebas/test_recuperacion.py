from pathlib import Path
import sqlite3
import stat
import tempfile
import unittest
from app.recuperacion import BackupInvalido, crear_backup, crear_datos_ficticios, hash_archivo, leer_inventario, restaurar_copia

class PruebasRecuperacion(unittest.TestCase):
    def setUp(self):
        self.temporal = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporal.cleanup)
        self.carpeta = Path(self.temporal.name)
        self.original = crear_datos_ficticios(self.carpeta)
        self.esperado = leer_inventario(self.original)
    def test_backup_conserva_datos(self):
        backup, resumen = crear_backup(self.original, self.carpeta)
        self.assertEqual(leer_inventario(backup), self.esperado)
        self.assertEqual(hash_archivo(backup), resumen)
    def test_backup_es_privado(self):
        backup, _ = crear_backup(self.original, self.carpeta)
        self.assertEqual(stat.S_IMODE(backup.stat().st_mode), 0o600)
    def test_restaurar_tras_borrado(self):
        backup, resumen = crear_backup(self.original, self.carpeta)
        with sqlite3.connect(self.original) as conexion:
            conexion.execute("DELETE FROM inventario")
        restaurada = restaurar_copia(backup, resumen, self.carpeta)
        self.assertEqual(leer_inventario(restaurada), self.esperado)
        self.assertEqual(leer_inventario(self.original), [])
    def test_no_sobrescribe_origen_o_backup(self):
        backup, resumen = crear_backup(self.original, self.carpeta)
        restaurada = restaurar_copia(backup, resumen, self.carpeta)
        self.assertEqual(len({self.original, backup, restaurada}), 3)
        self.assertEqual(hash_archivo(backup), resumen)
    def test_backup_alterado_rechazado(self):
        backup, resumen = crear_backup(self.original, self.carpeta)
        backup.write_bytes(b"alteracion ficticia")
        with self.assertRaises(BackupInvalido):
            restaurar_copia(backup, resumen, self.carpeta)
    def test_hash_incorrecto_no_crea_destino(self):
        backup, _ = crear_backup(self.original, self.carpeta)
        antes = set(self.carpeta.iterdir())
        with self.assertRaises(BackupInvalido):
            restaurar_copia(backup, "0" * 64, self.carpeta)
        self.assertEqual(set(self.carpeta.iterdir()), antes)
    def test_origen_ausente_no_se_crea(self):
        ruta = self.carpeta / "ausente.sqlite"
        with self.assertRaises(FileNotFoundError):
            crear_backup(ruta, self.carpeta)
        self.assertFalse(ruta.exists())
    def test_backup_no_es_simple_conteo(self):
        backup, resumen = crear_backup(self.original, self.carpeta)
        with sqlite3.connect(self.original) as conexion:
            conexion.execute("UPDATE inventario SET stock=0 WHERE id=1")
        restaurada = restaurar_copia(backup, resumen, self.carpeta)
        self.assertEqual(len(leer_inventario(self.original)), len(self.esperado))
        self.assertNotEqual(leer_inventario(self.original), leer_inventario(restaurada))

if __name__ == "__main__":
    unittest.main()
