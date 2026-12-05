"""Política de práctica para JSON pequeños. No es antivirus ni endpoint HTTP."""
import json
import os
import re
import uuid
from pathlib import Path

MAXIMO_BYTES = 65536

class SubidaRechazada(ValueError):
    pass

def pares_sin_duplicados(pares):
    resultado = {}
    for clave, valor in pares:
        if clave in resultado:
            raise SubidaRechazada("contenido")
        resultado[clave] = valor
    return resultado

def rechazar_constante(valor):
    raise SubidaRechazada("contenido")

def validar_subida(nombre_original, contenido):
    if not isinstance(nombre_original, str) or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_-]{0,63}\.json", nombre_original):
        raise SubidaRechazada("nombre")
    if not isinstance(contenido, bytes) or not 1 <= len(contenido) <= MAXIMO_BYTES:
        raise SubidaRechazada("tamano")
    try:
        documento = json.loads(contenido.decode("utf-8"), object_pairs_hook=pares_sin_duplicados, parse_constant=rechazar_constante)
    except (ValueError, UnicodeError, RecursionError):
        raise SubidaRechazada("contenido") from None
    if not isinstance(documento, dict) or set(documento) != {"titulo"}:
        raise SubidaRechazada("esquema")
    if not isinstance(documento["titulo"], str) or not 1 <= len(documento["titulo"]) <= 120:
        raise SubidaRechazada("esquema")
    return documento

def guardar_subida(directorio_privado, nombre_original, contenido):
    documento = validar_subida(nombre_original, contenido)
    # Directorio precreado, confiable y no accesible a escritores ajenos.
    # No aceptar directorios de almacenamiento enviados por el cliente.
    ruta_directorio = Path(directorio_privado)
    if ruta_directorio.is_symlink() or not ruta_directorio.is_dir():
        raise ValueError("Directorio privado inválido")
    nombre_interno = uuid.uuid4().hex + ".json"
    descriptor_directorio = os.open(ruta_directorio, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        descriptor_archivo = os.open(nombre_interno, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600, dir_fd=descriptor_directorio)
        try:
            with os.fdopen(descriptor_archivo, "w", encoding="utf-8") as archivo:
                json.dump(documento, archivo, ensure_ascii=True)
        except BaseException:
            os.unlink(nombre_interno, dir_fd=descriptor_directorio)
            raise
    finally:
        os.close(descriptor_directorio)
    return nombre_interno
