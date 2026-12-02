"""Verifica bytes contra un manifiesto previamente autenticado, no ejecuta archivos."""
import hashlib
from pathlib import Path


def verificar_release(directorio_release, manifiesto):
    directorio_base = Path(directorio_release).resolve(strict=True)
    if not manifiesto:
        raise ValueError("Manifiesto vacío")
    for nombre_relativo, hash_esperado in manifiesto.items():
        ruta_relativa = Path(nombre_relativo)
        if ruta_relativa.is_absolute() or ".." in ruta_relativa.parts:
            raise ValueError("Ruta no admitida")
        ruta_archivo = (directorio_base / ruta_relativa).resolve(strict=True)
        if not ruta_archivo.is_relative_to(directorio_base) or not ruta_archivo.is_file():
            raise ValueError("Archivo fuera de la release o tipo no admitido")
        hash_calculado = hashlib.sha256()
        with ruta_archivo.open("rb") as archivo:
            for bloque in iter(lambda: archivo.read(65536), b""):
                hash_calculado.update(bloque)
        if hash_calculado.hexdigest() != hash_esperado:
            raise ValueError("Integridad incorrecta")
    return True
