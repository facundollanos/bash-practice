"""Permisos de aplicación locales, no IAM de AWS ni autenticación implementada."""
from dataclasses import dataclass

@dataclass(frozen=True)
class IdentidadVerificada:
    usuario: str
    organizacion: str
    rol: str
    activa: bool = True

class AccesoDenegado(PermissionError):
    pass

ROLES = {"lector", "editor", "admin"}
ACCIONES = {"leer", "crear", "borrar"}

def autorizar(identidad, accion, recurso=None):
    if not isinstance(identidad, IdentidadVerificada):
        return False, "identidad"
    if not isinstance(identidad.usuario, str) or not identidad.usuario or not isinstance(identidad.organizacion, str) or not identidad.organizacion:
        return False, "identidad"
    if identidad.activa is not True:
        return False, "inactiva"
    if not isinstance(identidad.rol, str) or identidad.rol not in ROLES:
        return False, "rol"
    if not isinstance(accion, str) or accion not in ACCIONES:
        return False, "accion"
    if accion == "crear":
        return (True, "permitido") if identidad.rol in {"editor", "admin"} else (False, "permiso")
    if not isinstance(recurso, dict) or recurso.get("organizacion") != identidad.organizacion:
        return False, "alcance"
    es_propietario = recurso.get("propietario") == identidad.usuario
    if accion == "leer" and (es_propietario or identidad.rol == "admin"):
        return True, "permitido"
    if accion == "borrar" and (identidad.rol == "admin" or (identidad.rol == "editor" and es_propietario)):
        return True, "permitido"
    return False, "permiso"

def crear_recurso(identidad, datos_cliente, almacen):
    permitido, motivo = autorizar(identidad, "crear")
    if not permitido:
        raise AccesoDenegado(motivo)
    # No aceptar rol, propietario u organización enviados por el cliente.
    if not isinstance(datos_cliente, dict) or set(datos_cliente) != {"titulo"}:
        raise ValueError("campos")
    titulo = datos_cliente["titulo"]
    if not isinstance(titulo, str) or not 1 <= len(titulo) <= 100:
        raise ValueError("titulo")
    nuevo_id = max(almacen, default=0) + 1
    almacen[nuevo_id] = {"titulo": titulo, "propietario": identidad.usuario, "organizacion": identidad.organizacion}
    return nuevo_id

def borrar_recurso(identidad, identificador, almacen):
    recurso = almacen.get(identificador)
    permitido, motivo = autorizar(identidad, "borrar", recurso)
    if not permitido:
        raise AccesoDenegado(motivo)
    del almacen[identificador]
