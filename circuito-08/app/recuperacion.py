"""Backup/restauración de práctica; siempre crea nuevos archivos, no reemplaza bases."""
import hashlib
import os
from pathlib import Path
import sqlite3
import tempfile

class BackupInvalido(ValueError):
    pass

def abrir_lectura(ruta_base):
    # mode=ro evita que un typo cree una base vacía.
    ruta = Path(ruta_base).resolve(strict=True)
    return sqlite3.connect(ruta.as_uri() + "?mode=ro", uri=True)

def hash_archivo(ruta_archivo):
    resumen = hashlib.sha256()
    with open(ruta_archivo, "rb") as archivo:
        for bloque in iter(lambda: archivo.read(65536), b""):
            resumen.update(bloque)
    return resumen.hexdigest()

def leer_inventario(ruta_base):
    conexion = abrir_lectura(ruta_base)
    try:
        if conexion.execute("PRAGMA quick_check").fetchall() != [("ok",)]:
            raise BackupInvalido("integridad_sqlite")
        return conexion.execute("SELECT id, nombre, stock FROM inventario ORDER BY id").fetchall()
    finally:
        conexion.close()

def copiar_base_nueva(ruta_origen, directorio_destino, prefijo):
    directorio = Path(directorio_destino)
    if not directorio.is_dir() or directorio.is_symlink():
        raise ValueError("Directorio de confianza inválido")
    # Todos los archivos destino son únicos y privados. No usar una carpeta compartida.
    origen = abrir_lectura(ruta_origen)
    ruta_destino = None
    try:
        descriptor, ruta_temporal = tempfile.mkstemp(prefix=prefijo, suffix=".sqlite", dir=directorio)
        ruta_destino = Path(ruta_temporal)
        os.close(descriptor)
        destino = sqlite3.connect(ruta_destino)
        try:
            origen.backup(destino)
        finally:
            destino.close()
        leer_inventario(ruta_destino)
        return ruta_destino
    except BaseException:
        if ruta_destino is not None:
            ruta_destino.unlink(missing_ok=True)
        raise
    finally:
        origen.close()

def crear_backup(ruta_origen, directorio_backups):
    ruta_backup = copiar_base_nueva(ruta_origen, directorio_backups, "backup-")
    return ruta_backup, hash_archivo(ruta_backup)

def restaurar_copia(ruta_backup, hash_esperado, directorio_restauracion):
    # El hash esperado debe llegar de una evidencia confiable, no del mismo atacante.
    if hash_archivo(ruta_backup) != hash_esperado:
        raise BackupInvalido("hash_incorrecto")
    return copiar_base_nueva(ruta_backup, directorio_restauracion, "restaurada-")

def crear_datos_ficticios(directorio):
    descriptor, ruta_temporal = tempfile.mkstemp(prefix="original-", suffix=".sqlite", dir=directorio)
    os.close(descriptor)
    conexion = sqlite3.connect(ruta_temporal)
    try:
        conexion.execute("CREATE TABLE inventario (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, stock INTEGER NOT NULL)")
        conexion.executemany("INSERT INTO inventario VALUES (?, ?, ?)", [(1, "Cuaderno", 10), (2, "Lapiz", 20), (3, "Carpeta", 5)])
        conexion.commit()
    finally:
        conexion.close()
    return Path(ruta_temporal)
