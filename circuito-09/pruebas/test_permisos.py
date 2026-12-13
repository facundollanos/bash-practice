from copy import deepcopy
import unittest
from app.permisos import AccesoDenegado, IdentidadVerificada, autorizar, borrar_recurso, crear_recurso

class PruebasPermisos(unittest.TestCase):
    def setUp(self):
        self.lector = IdentidadVerificada("ana", "equipo-a", "lector")
        self.editor = IdentidadVerificada("ana", "equipo-a", "editor")
        self.admin = IdentidadVerificada("ana", "equipo-a", "admin")
        self.almacen = {1: {"titulo":"Propio", "propietario":"ana", "organizacion":"equipo-a"}, 2: {"titulo":"Ajeno", "propietario":"luis", "organizacion":"equipo-a"}, 3: {"titulo":"Otro equipo", "propietario":"ana", "organizacion":"equipo-b"}}
    def test_lector_lee_propio(self):
        self.assertTrue(autorizar(self.lector, "leer", self.almacen[1])[0])
    def test_lector_no_lee_ajeno(self):
        self.assertFalse(autorizar(self.lector, "leer", self.almacen[2])[0])
    def test_lector_no_crea(self):
        with self.assertRaises(AccesoDenegado):
            crear_recurso(self.lector, {"titulo":"Nuevo"}, self.almacen)
    def test_editor_crea_con_propietario_verificado(self):
        identificador = crear_recurso(self.editor, {"titulo":"Nuevo"}, self.almacen)
        self.assertEqual(self.almacen[identificador]["propietario"], "ana")
        self.assertEqual(self.almacen[identificador]["organizacion"], "equipo-a")
    def test_no_acepta_rol_del_cliente(self):
        antes = deepcopy(self.almacen)
        with self.assertRaises(ValueError):
            crear_recurso(self.editor, {"titulo":"Nuevo", "rol":"admin"}, self.almacen)
        self.assertEqual(self.almacen, antes)
    def test_editor_borra_propio(self):
        borrar_recurso(self.editor, 1, self.almacen)
        self.assertNotIn(1, self.almacen)
    def test_denegacion_no_modifica_datos(self):
        antes = deepcopy(self.almacen)
        with self.assertRaises(AccesoDenegado):
            borrar_recurso(self.editor, 2, self.almacen)
        self.assertEqual(self.almacen, antes)
    def test_admin_borra_en_su_organizacion(self):
        borrar_recurso(self.admin, 2, self.almacen)
        self.assertNotIn(2, self.almacen)
    def test_admin_no_cruza_organizaciones(self):
        for accion in ["leer", "borrar"]:
            self.assertFalse(autorizar(self.admin, accion, self.almacen[3])[0])
    def test_inactivo_denegado(self):
        usuario = IdentidadVerificada("ana", "equipo-a", "admin", activa=False)
        self.assertFalse(autorizar(usuario, "leer", self.almacen[1])[0])
    def test_accion_desconocida_denegada(self):
        self.assertFalse(autorizar(self.admin, "cambiar_roles")[0])
    def test_identidad_o_rol_desconocidos_denegados(self):
        for identidad in [None, {"rol":"admin"}, IdentidadVerificada("ana", "equipo-a", "superadmin")]:
            self.assertFalse(autorizar(identidad, "leer", self.almacen[1])[0])

if __name__ == "__main__":
    unittest.main()
