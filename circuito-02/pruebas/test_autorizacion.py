import unittest
from app.autorizacion import puede_eliminar_proyecto

class PruebasAutorizacion(unittest.TestCase):
    def test_admin_propietario(self):
        self.assertTrue(puede_eliminar_proyecto("admin", "ana", "ana"))
    def test_miembro_propietario(self):
        self.assertFalse(puede_eliminar_proyecto("miembro", "ana", "ana"))
    def test_admin_ajeno(self):
        self.assertFalse(puede_eliminar_proyecto("admin", "ana", "luis"))
    def test_anonimo(self):
        self.assertFalse(puede_eliminar_proyecto(None, "ana", None))

if __name__ == "__main__":
    unittest.main()
