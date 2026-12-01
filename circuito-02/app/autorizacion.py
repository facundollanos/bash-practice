"""Dominio de una API: recibe identidad ya autenticada por una capa externa."""

def puede_eliminar_proyecto(rol_usuario, propietario_usuario, usuario_actual):
    # Política explícita: únicamente administradores que sean propietarios.
    return rol_usuario == "admin" and propietario_usuario == usuario_actual
