import unittest
from app.busquedas import ConsultaRechazada, buscar_productos, crear_base_practica

class PruebasBusqueda(unittest.TestCase):
    def setUp(self):
        self.conexion = crear_base_practica()
        self.addCleanup(self.conexion.close)
    def test_busqueda_normal(self):
        self.assertEqual(buscar_productos(self.conexion, "ana", "Cuaderno"), [(1, "Cuaderno", 300)])
    def test_comilla_legitima(self):
        self.assertEqual(buscar_productos(self.conexion, "ana", "O'Reilly")[0][0], 2)
    def test_no_devuelve_datos_ajenos(self):
        self.assertEqual(buscar_productos(self.conexion, "luis", "Cuaderno"), [(3, "Cuaderno", 200)])
    def test_cadena_parecida_a_sql_es_dato(self):
        self.assertEqual(buscar_productos(self.conexion, "ana", "' OR 1=1 --"), [])
    def test_no_ejecuta_segunda_sentencia(self):
        self.assertEqual(buscar_productos(self.conexion, "ana", "'; DROP TABLE productos; --"), [])
        self.assertEqual(self.conexion.execute("SELECT COUNT(*) FROM productos").fetchone()[0], 4)
    def test_orden_fuera_de_lista(self):
        with self.assertRaises(ConsultaRechazada):
            buscar_productos(self.conexion, "ana", "Cuaderno", "nombre; DROP TABLE productos")
    def test_orden_permitido(self):
        self.assertEqual(buscar_productos(self.conexion, "ana", "Cuaderno", "precio")[0][0], 1)
    def test_tamano_entrada(self):
        with self.assertRaises(ConsultaRechazada):
            buscar_productos(self.conexion, "ana", "x" * 101)
    def test_identidad_ausente(self):
        with self.assertRaises(ConsultaRechazada):
            buscar_productos(self.conexion, None, "Cuaderno")
    def test_tipo_no_admitido(self):
        with self.assertRaises(ConsultaRechazada):
            buscar_productos(self.conexion, "ana", ["Cuaderno"])

if __name__ == "__main__":
    unittest.main()
