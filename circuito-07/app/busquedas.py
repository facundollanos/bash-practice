"""Consulta local de práctica: identidad del usuario debe venir de autenticación."""
import sqlite3

COLUMNAS_ORDEN = {"nombre": "nombre", "precio": "precio_centavos"}

class ConsultaRechazada(ValueError):
    pass

def crear_base_practica():
    conexion = sqlite3.connect(":memory:")
    conexion.execute("CREATE TABLE productos (id INTEGER PRIMARY KEY, propietario TEXT NOT NULL, nombre TEXT NOT NULL, precio_centavos INTEGER NOT NULL)")
    conexion.executemany("INSERT INTO productos VALUES (?, ?, ?, ?)", [
        (1, "ana", "Cuaderno", 300),
        (2, "ana", "O'Reilly", 500),
        (3, "luis", "Cuaderno", 200),
        (4, "ana", "Lapiz", 100),
    ])
    conexion.commit()
    return conexion

def buscar_productos(conexion, usuario_autenticado, nombre_exacto, orden="nombre"):
    if not isinstance(usuario_autenticado, str) or not 1 <= len(usuario_autenticado) <= 80:
        raise ConsultaRechazada("identidad")
    if not isinstance(nombre_exacto, str) or not 1 <= len(nombre_exacto) <= 100:
        raise ConsultaRechazada("entrada")
    if not isinstance(orden, str) or orden not in COLUMNAS_ORDEN:
        raise ConsultaRechazada("orden")
    # Los valores se parametrizan. Los identificadores NO se parametrizan con ?:
    # el fragmento ORDER BY viene exclusivamente de una lista fija interna.
    columna_permitida = COLUMNAS_ORDEN[orden]
    consulta = (
        "SELECT id, nombre, precio_centavos FROM productos "
        "WHERE propietario = ? AND nombre = ? "
        f"ORDER BY {columna_permitida}, id"
    )
    return conexion.execute(consulta, (usuario_autenticado, nombre_exacto)).fetchall()
