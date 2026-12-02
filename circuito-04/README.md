# Circuito 04: prevenir datos sensibles en logs

Escenario: una API recibe entradas con datos que no deberían terminar en logs.
El logger construye un evento desde una lista de campos Y valores permitidos,
en lugar de serializar la petición completa. Datos ficticios, sin servidor real.

```text
OWASP: requisito de logging seguro -> tests + SonarQube
-> Checkov: configuración de imagen -> Trivy: componentes/SBOM
-> eventos operativos -> Elastic o QRadar
-> MITRE: contexto de posible exposición -> NIST: gestión y respuesta
```

## Ejecutar la parte local

```bash
cd /home/facundo/personal/automatizaciones-bash/circuito-04
bash ejecutar-local.sh
```

Python 3. Seis tests y selección offline de un evento de rechazo. No imprime
peticiones ni secretos. Un rechazo de esquema NO demuestra que hubo filtración.
Los eventos son fixtures separadas, no generadas automáticamente por el logger.
Para integrarlo en una API hay que capturar la excepción sin volcar datos crudos
y emitir un evento fijo de rechazo como el de la fixture.

## OWASP

03-owasp/ejercicio.txt describe el requisito. Tests con un canario ficticio
comprueban campos sensibles omitidos, valores arbitrarios rechazados y tipos.
El ejemplo no sanea middleware, errores de terceros, proxies ni trazas externas.
Los errores del logger usan mensajes fijos para evitar exponer el valor rechazado.
No basta asegurar esta función: revisar todos los productores y destinos de logs.
Referencia: https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html

## SonarQube

Desde la raíz del circuito, con scanner/servidor preparados y token SONAR_TOKEN:

```bash
sonar-scanner -Dproject.settings=02-sonarqube/sonar-project.properties \
  -Dsonar.host.url=http://localhost:9000 -Dsonar.qualitygate.wait=true
```

localhost presupone servidor local propio; usar HTTPS remoto. El análisis no
promete detectar toda filtración: los tests de política son evidencia diferente.
No instalado/ejecutado aquí. Referencia: https://docs.sonarsource.com/sonarqube-server/

## Checkov

```bash
checkov -f 01-checkov/Dockerfile --framework dockerfile
```

El Dockerfile es para análisis estático, no prueba runtime. Puede señalar imagen
no fijada por digest u otros controles. No se promete un informe limpio. No se
construye automáticamente. Referencia: https://www.checkov.io/

## Trivy

Desde la raíz del circuito, si disponés de Docker y Trivy:

```bash
docker build -f 06-trivy/Dockerfile -t circuito-04:local .
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 10 circuito-04:local
trivy image --format cyclonedx --output /tmp/circuito04-sbom.json circuito-04:local
```

Comandos independientes: hallazgos devuelven 10. Imagen base móvil por simplicidad;
fijar digest revisado en producción. Puede descargar capas/bases. No se ejecutaron
al crear el laboratorio. SBOM inventaría, no demuestra ausencia de secretos.
Referencia: https://trivy.dev/docs/latest/supply-chain/sbom/

## Elastic

07-elastic/consulta.kql selecciona event.action logging_schema_rejected con outcome
failure. Datos ECS e ingestión deben configurarse aparte. JSONL no es payload bulk
listo para importar. Fechas fijas del 2026-12-02: elegir ese rango o actualizar una
copia al probar reglas recientes. Para una alerta definir índices, frecuencia,
ventana y supresión. No se crearon reglas remotas ni se ingestado datos.
Referencia: https://www.elastic.co/docs/solutions/security/detect-and-alert/

## QRadar

08-qradar/consulta.aql busca el marcador en el payload. Es una consulta de
investigación, no regla ni offense automática. Configurar log source/DSM y usar
QIDs validados si se lleva a producción. Cambiar el rango de últimos 30 minutos
para fixtures históricas. No ejecutar sobre datos privados sin autorización.
Referencia: https://www.ibm.com/docs/en/qradar-on-cloud?topic=aql-query-structure

## MITRE ATT&CK

T1552.001 (Credentials In Files) contextualiza el riesgo de que un adversario
busque credenciales guardadas, incluso en logs. Ni un log inseguro ni una entrada
rechazada prueban esa actividad. No implementamos detección de lectura de archivos:
05-mitre/hipotesis.txt explica la diferencia y los límites.
Referencia: https://attack.mitre.org/techniques/T1552/001/

## NIST CSF 2.0

04-nist/controles.csv organiza política, inventario, protección, detección,
respuesta y recuperación. Todas las tareas están pendientes hasta tener evidencia
real. Si se confirma exposición de credenciales reales, evaluar rotación/revocación
y acceso a copias, no solo borrar una línea. No es certificación ni programa completo.
Referencia: https://www.nist.gov/cyberframework

## Validación

Se ejecutaron seis tests y selección de eventos sintéticos, además de sintaxis
Bash/Python y lectura CSV/JSONL. Sin ejecución de Docker, Checkov, Trivy, SonarQube,
Elastic, QRadar o AWS. YAML/Dockerfiles revisados estáticamente, no por plataformas.
