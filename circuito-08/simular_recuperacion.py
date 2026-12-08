"""Solo modifica bases ficticias recién creadas dentro de la carpeta de evidencia."""
from datetime import datetime, timezone
import json
from pathlib import Path
import sqlite3
import sys
import time
from app.recuperacion import BackupInvalido, crear_backup, crear_datos_ficticios, leer_inventario, restaurar_copia

def main():
    carpeta = Path(sys.argv[1])
    original = crear_datos_ficticios(carpeta)
    esperado = leer_inventario(original)
    backup, resumen = crear_backup(original, carpeta)
    # Se guarda evidencia, no datos de inventario en el log.
    (carpeta / "manifiesto.json").write_text(json.dumps({"backup": backup.name, "sha256": resumen}) + "\n")
    with sqlite3.connect(original) as conexion:
        conexion.execute("DELETE FROM inventario")
    inicio = time.perf_counter()
    restaurada = restaurar_copia(backup, resumen, carpeta)
    duracion = time.perf_counter() - inicio
    if leer_inventario(restaurada) != esperado or leer_inventario(original) != []:
        raise SystemExit("La restauración no coincide con lo esperado")
    alterado = carpeta / "backup-alterado-de-prueba.sqlite"
    alterado.write_bytes(b"copia ficticia alterada, no usar")
    try:
        restaurar_copia(alterado, resumen, carpeta)
    except BackupInvalido:
        pass
    else:
        raise SystemExit("Se aceptó una copia alterada")
    eventos = []
    for indice, resultado in [(1, "success"), (2, "failure")]:
        eventos.append({"@timestamp": datetime.now(timezone.utc).isoformat(), "event": {"id": f"restauracion-{indice}", "action": "restore_validation", "outcome": resultado}, "reason": "ninguno" if resultado == "success" else "hash_incorrecto", "message": "restore_verified" if resultado == "success" else "restore_verification_failed"})
    (carpeta / "eventos.jsonl").write_text("".join(json.dumps(evento) + "\n" for evento in eventos))
    (carpeta / "metricas.prom").write_text(
        "# HELP practica_restore_cases Casos de restauracion de esta simulacion\n"
        "# TYPE practica_restore_cases gauge\n"
        'practica_restore_cases{result="success"} 1\n'
        'practica_restore_cases{result="failure"} 1\n'
        "# HELP practica_restore_last_duration_seconds Duracion local de la copia restaurada\n"
        "# TYPE practica_restore_last_duration_seconds gauge\n"
        f"practica_restore_last_duration_seconds {duracion:.6f}\n"
    )
    print("1. Base ficticia: 3 registros. 2. Backup verificado. 3. Borrado local: 0 registros.")
    print("4. Restauración NUEVA: 3 registros y contenido exacto. 5. Copia alterada rechazada.")
    print("La base original no se reemplazó; no hubo cambio de aplicación ni recuperación de producción.")

if __name__ == "__main__":
    main()
