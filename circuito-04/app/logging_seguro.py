"""Construye logs desde campos y valores permitidos; no vuelca peticiones crudas."""
import json

ACCIONES_PERMITIDAS = {"login", "consulta", "logout"}
RESULTADOS_PERMITIDOS = {"success", "failure"}


def construir_evento(datos_peticion):
    if not isinstance(datos_peticion, dict):
        raise ValueError("Entrada inválida")
    accion = datos_peticion.get("accion")
    resultado = datos_peticion.get("resultado")
    if not isinstance(accion, str) or accion not in ACCIONES_PERMITIDAS:
        raise ValueError("Acción no permitida")
    if not isinstance(resultado, str) or resultado not in RESULTADOS_PERMITIDOS:
        raise ValueError("Resultado no permitido")
    duracion_ms = datos_peticion.get("duracion_ms", 0)
    if type(duracion_ms) is not int or not 0 <= duracion_ms <= 600000:
        raise ValueError("Duración inválida")
    # No copiar contraseñas, tokens, headers, body, nombres ni texto libre.
    return json.dumps({"event": {"action": accion, "outcome": resultado}, "duracion_ms": duracion_ms}, sort_keys=True)
