"""Práctica de control de acceso a objetos; no inicia servidores."""
import unittest

TAREAS = {42: {"propietario": "ana", "titulo": "Privada"}}


def consultar_tarea(usuario_autenticado, identificador_tarea):
    tarea = TAREAS.get(identificador_tarea)
    if tarea is None or tarea["propietario"] != usuario_autenticado:
        raise PermissionError("Recurso no disponible")
    return tarea["titulo"]


class PruebasAutorizacion(unittest.TestCase):
    def test_propietario_accede(self):
        self.assertEqual(consultar_tarea("ana", 42), "Privada")

    def test_otro_usuario_no_accede(self):
        with self.assertRaises(PermissionError):
            consultar_tarea("luis", 42)

    def test_recurso_inexistente_no_se_expone(self):
        with self.assertRaises(PermissionError):
            consultar_tarea("ana", 999)


if __name__ == "__main__":
    unittest.main()
