# Circuito 08: un backup no está probado hasta que restaurás

Objetivo: practicar una recuperación real sobre SQLite descartable, sin tocar
bases o backups propios. Cada ejecución crea sus archivos nuevos en /tmp.

## Primero seguí esta historia

```bash
cd /home/facundo/personal/automatizaciones-bash/circuito-08
bash ejecutar-local.sh
```

Python 3 con sqlite3. El script corre ocho pruebas y después:

1. Crea una base ficticia con 3 productos.
2. Hace un backup usando Connection.backup() de SQLite, no cp de una DB activa.
3. Guarda su SHA256 y verifica SQLite y los registros del ejemplo.
4. Borra los registros SOLO de esa base ficticia recién creada.
5. Restaura el backup en un archivo NUEVO, sin reemplazar original ni backup.
6. Compara todos los registros restaurados con los esperados, no solo su cantidad.
7. Intenta restaurar una copia de texto alterada y comprueba que se rechaza.

Resultado: original ficticio con cero registros; nueva base restaurada con los
3 originales; copia alterada rechazada. No es un failover ni un cambio de aplicación.
Una recuperación de producción necesita además validar lectores, permisos,
concurrencia, cutover y decisión operativa.

Leé en este orden:
- simular_recuperacion.py: cuenta la historia completa.
- app/recuperacion.py: implementa backup, hash y restauración.
- pruebas/test_recuperacion.py: comprueba condiciones normales y fallos.

## Archivos que deja

La ruta /tmp/circuito08-XXXXXX se imprime al terminar. Carpeta privada 700;
archivos nuevos privados 600 por umask/mkstemp:
- original-*.sqlite: únicamente la base ficticia modificada por la simulación.
- backup-*.sqlite: copia previa al borrado.
- restaurada-*.sqlite: nueva base verificada.
- backup-alterado-de-prueba.sqlite: texto inocuo para probar rechazo.
- manifiesto.json: nombre del backup y hash esperado.
- eventos.jsonl y metricas.prom: evidencia sin filas ni datos del inventario.

Los archivos de /tmp no se borran automáticamente para que puedas inspeccionarlos.
No subir bases, manifiestos o reportes con datos reales a Git. Un mismo usuario
puede modificar las copias de esta demo: permisos privados no son inmutabilidad.

## Conceptos que conectan con el trabajo

- **Backup:** crear una copia recuperable.
- **Restauración:** materializarla y comprobar contenido y funcionamiento.
- **RPO:** cuánto historial de cambios aceptás perder. Una copia puntual no incluye
  lo ocurrido después: este ejemplo NO implementa recuperación a un instante.
- **RTO:** objetivo de tiempo para recuperar el servicio. La duración de la copia
  local medida aquí NO es un RTO end-to-end ni un objetivo establecido.
- **Integridad:** PRAGMA quick_check y comparación de datos aportan controles;
  quick_check no valida todas las reglas de negocio ni reemplaza un ensayo completo.

SHA256 guardado junto a la copia detecta cambios si el hash esperado sigue siendo
confiable. No es firma: si alteran ambos, no demuestra autenticidad. No hay cifrado,
retención, ubicación independiente, claves externas o almacenamiento inmutable.
Usar solo DB creadas por el laboratorio; no es un analizador seguro de bases hostiles.
Las carpetas de destino deben ser confiables, sin escritores ajenos. La validación
de hash y uso del archivo no es inmune a carreras si alguien puede reemplazarlo.

## Cómo participan las ocho herramientas y marcos

| Elemento | Tarea en este circuito |
|---|---|
| OWASP | Definir integridad, privacidad y acceso a copias |
| SonarQube | Revisar el código de backup/restauración |
| Checkov | Revisar el Job que ejecutaría los tests |
| Trivy | Analizar componentes de la imagen de pruebas |
| Elastic | Consultar eventos de restauración fallida |
| QRadar | Investigar el marcador de fallo en payload |
| MITRE ATT&CK | Contextualizar posible sabotaje de recuperación |
| NIST CSF | Asignar responsabilidades y evidencia, especialmente RECOVER |

Las pruebas locales NO ejecutan estas plataformas ni crean recursos externos.

### OWASP

03-owasp/requisitos.txt: restringir acceso, no exponer backups por HTTP, comprobar
integridad y restauración. No representa todo OWASP ni certifica almacenamiento.
https://cheatsheetseries.owasp.org/cheatsheets/Database_Security_Cheat_Sheet.html

### SonarQube

Desde la raíz, con servidor, scanner y token SONAR_TOKEN ya preparados:

```bash
sonar-scanner -Dproject.settings=02-sonarqube/sonar-project.properties \
  -Dsonar.host.url=http://localhost:9000 -Dsonar.qualitygate.wait=true
```

localhost presupone servidor propio local; remoto por HTTPS. No se promete un
Quality Gate limpio; las políticas/ediciones afectan cobertura. Un scanner no
certifica que se puedan restaurar los datos de negocio.
https://docs.sonarsource.com/sonarqube-server/

### Checkov

```bash
checkov -f 01-checkov/job.yaml --framework kubernetes
```

Job de tests, no servidor, con raíz de solo lectura y /tmp escribible acotado.
No ejecutar kubectl apply para esta práctica. Puede señalar imagen sin digest u
otros controles. No hubo validación de API Kubernetes ni Checkov real.
https://www.checkov.io/

### Trivy

Desde la raíz del circuito, con Docker y Trivy disponibles:

```bash
docker build -f 06-trivy/Dockerfile -t circuito-08:local .
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 10 circuito-08:local
trivy image --format cyclonedx --output /tmp/circuito08-sbom.json circuito-08:local
```

Comandos independientes: 10 ante hallazgos de la política. Pueden descargar bases
y capas. Fijar imagen base por digest revisado en uso real. No se publican imágenes
ni se ejecutó Docker/Trivy aquí. SBOM no valida la copia de datos.
https://trivy.dev/docs/latest/supply-chain/sbom/

### Elastic y QRadar

07-elastic/consulta.kql selecciona restore_validation con outcome failure.
08-qradar/consulta.aql busca restore_verification_failed en el payload de 30 min.
Necesitan ingesta y normalización/DSM; el JSONL no configura ninguna plataforma.
No se crean reglas, ofensas o notificaciones. Un fallo de hash no prueba sabotaje:
puede ser corrupción o copia/manifest equivocado. Eventos usan la hora actual UTC.
https://www.elastic.co/docs/solutions/security/detect-and-alert/
https://www.ibm.com/docs/en/qradar-on-cloud?topic=aql-query-structure

### MITRE ATT&CK y NIST

05-mitre/hipotesis.txt relaciona T1490 (Inhibit System Recovery). La simulación NO
desactiva mecanismos de recuperación ni borra backups; solo genera datos locales.
Un evento de fallo no implementa cobertura T1490: investigar cambios, procesos y
accesos con fuentes apropiadas. No asumir ataque a partir de un error.
04-nist/controles.csv asigna tareas a las seis funciones, pendientes de completar
con evidencia real. El CSV no es certificación ni programa de continuidad completo.
https://attack.mitre.org/techniques/T1490/
https://www.nist.gov/cyberframework

## Observabilidad opcional

Métricas GAUGE representan dos casos de un ensayo finito: success=1 y failure=1.
La duración corresponde a la restauración local verificada, no disponibilidad/RTO.
No usar rate para convertir esos snapshots en operaciones por segundo.

Para servir únicamente metricas.prom, en otra terminal (sustituí la carpeta real):

```bash
python3 observabilidad/servir-metricas.py /tmp/circuito08-XXXXXX/metricas.prom
```

Solo /metrics en 127.0.0.1:8018. No sirve bases ni JSONL; Ctrl+C para detener.
Con Prometheus BINARIO en el mismo host, no el contenedor de otro circuito:

```bash
cd observabilidad
promtool check rules alertas.yml
prometheus --config.file=prometheus.yml --web.listen-address=127.0.0.1:9098 --storage.tsdb.path=/tmp/circuito08-tsdb
```

El TSDB debe ser dedicado, sin datos ajenos. En Docker hay que adaptar targets:
127.0.0.1 pertenece a cada contenedor. La alerta informa un caso fallido acumulado
por 10s y permanece activa mientras se sirva el snapshot. No incluye Alertmanager.
up=1 solo significa que el archivo sigue scrapeable, no que el proceso de backup
esté ejecutándose ni que backups reales sean recientes.

Dashboard importable con datasource UID prometheus-recuperacion. El YAML de
datasource sirve para Grafana NATIVO en el mismo host; no se copia automáticamente.
En Grafana Docker adaptar URL y elegir el datasource correcto al importar.
No se arrancaron ni validaron renderizado/alertas en plataformas reales.

## Verificación realizada

Ocho pruebas reales, simulación completa, contenido restaurado exacto, permisos,
logs y métricas; sintaxis Bash/Python y formatos YAML/JSON/CSV. No se abrieron puertos
ni se ejecutaron scanners, contenedores o SIEM. No se tocaron bases propias/remotas.
