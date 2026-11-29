"""Código solo para análisis estático: no ejecutar con datos externos."""
import subprocess


def ejecutar_comando_inseguro(texto_usuario):
    # Ejemplo deliberado: shell=True con entrada externa merece revisión.
    # La detección exacta depende de las reglas/edición del analizador.
    return subprocess.run(texto_usuario, shell=True, check=True)


def consultar_version_python():
    # Argumentos fijos y sin shell: evita interpretar metacaracteres de entrada.
    return subprocess.run(["python3", "--version"], check=True)
