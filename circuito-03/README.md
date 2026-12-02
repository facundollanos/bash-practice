# Circuito 03: integridad de una release y cadena de suministro

Historia: queremos verificar una release antes de promoverla, registrar fallos y
poder volver a una versión confiable. Ocho elementos, con tareas diferentes:

1. OWASP define el riesgo y las pruebas de integridad.
2. SonarQube revisa el código que verifica los artefactos.
3. Checkov revisa el workflow que ejecuta los controles.
4. Trivy analiza la imagen y genera su inventario.
5. Elastic o QRadar seleccionan eventos de verificación fallida.
6. MITRE contextualiza la hipótesis de alteración de cadena de suministro.
7. NIST organiza responsables, evidencia y recuperación.

Elastic y QRadar son dos alternativas; no hace falta instalar ambos.

## Ejecutar lo local

```bash
cd /home/facundo/personal/automatizaciones-bash/circuito-03
bash ejecutar-local.sh
```

Requiere Python 3.9+ y OpenSSL. Ejecuta cinco pruebas de integridad, genera claves
RSA efímeras en una carpeta privada de /tmp, firma un texto, verifica, lo modifica
y comprueba el rechazo. Borra esos temporales al terminar. La firma y las pruebas
de hashes son ejercicios separados: el texto firmado NO es un manifiesto de
release utilizable. En producción se firma el manifiesto REAL y después se validan
sus hashes en un directorio aislado. No hay descarga, ejecución de artefactos ni
credenciales persistentes. Los logs sintéticos se validan por separado offline.

## OWASP y lógica Python

03-owasp/ejercicio.txt y app/integridad.py: validación de rutas y SHA256 contra un
manifiesto previamente autenticado. Los tests cubren original, alteración, ruta
ascendente, manifiesto vacío y archivo ausente. No se valida todo posible schema,
no se rechazan archivos adicionales no enumerados y no se evita por completo una
carrera entre comprobar y usar archivos (TOCTOU). No es un extractor ni antivirus.
Referencia: https://top10.owasp.org/

## SonarQube

Con servidor y scanner propios, token por SONAR_TOKEN, desde la raíz del circuito:

```bash
sonar-scanner -Dproject.settings=02-sonarqube/sonar-project.properties \
  -Dsonar.host.url=http://localhost:9000 -Dsonar.qualitygate.wait=true
```

localhost es un servidor local; remoto por HTTPS. No hay instalación incluida.
Un Quality Gate aprobado no demuestra que la confianza de las claves esté bien
implementada. Edición, reglas y lenguaje afectan cobertura.
Referencia: https://docs.sonarsource.com/sonarqube-server/

## Checkov y GitHub Actions

```bash
checkov -f 01-checkov/workflow-ejemplo.yml --framework github_actions
```

Workflow de análisis guardado FUERA de .github/workflows, por eso no se activa.
El ejemplo usa checkout@v4 por legibilidad: en un pipeline real fijar un SHA
revisado. La ruta de trabajo presupone automatizaciones-bash en la raíz del repo;
si la raíz del repo ES automatizaciones-bash, cambiar a circuito-03.
No firma releases reales ni tiene permisos de despliegue. Puede haber hallazgos,
no se promete un check limpio. No se ejecutó Checkov ni Actions.
Referencia: https://www.checkov.io/

## Trivy

Desde la raíz del circuito, si querés construir y analizar:

```bash
docker build -f 06-trivy/Dockerfile -t circuito-03:local .
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 10 circuito-03:local
trivy image --format cyclonedx --output /tmp/circuito03-sbom.json circuito-03:local
```

Son comandos separados: un análisis con hallazgos devuelve 10 y no debe impedir
por accidente generar evidencia. Requieren Docker/Trivy y pueden descargar
imágenes/checks. La imagen ejecuta tests, no la demo OpenSSL (no está instalado
como requisito explícito en esa imagen). Fijar digest base en uso real.
Referencia: https://trivy.dev/docs/latest/supply-chain/sbom/

## Elastic

07-elastic/consulta.kql filtra event.action release_verification y outcome failure.
Necesita ingestión y campos ECS. eventos-sinteticos.jsonl es una fixture, no una
petición bulk lista. Fechas fijas: seleccionar rango histórico o actualizar una
copia antes de probar "últimos minutos". Convertir a regla requiere definir índice,
frecuencia, retrospectiva y supresión. No se creó ninguna regla remota.
Referencia: https://www.elastic.co/docs/solutions/security/detect-and-alert/

## QRadar

08-qradar/consulta.aql busca marcador release_verification_failed en payload en
30 minutos. Es una búsqueda de investigación, no una regla de correlación.
Adaptar log sources, QIDs, extracción DSM, rango temporal y rendimiento antes de
usar en producción. No valida firma desde QRadar: consume un evento del verificador.
Referencia: https://www.ibm.com/docs/en/qradar-on-cloud?topic=aql-query-structure

## MITRE ATT&CK

05-mitre/hipotesis.txt: T1195.002 (Compromise Software Supply Chain). Un fallo de
verificación también puede ser corrupción o configuración incorrecta; investigar,
no atribuir automáticamente compromiso. Una clave del firmante robada puede dar
firmas válidas. No se simulan ataques ni se ejecuta contenido malicioso.
Referencia: https://attack.mitre.org/techniques/T1195/002/

## NIST CSF 2.0

04-nist/evidencias.csv relaciona las seis funciones con controles concretos.
Completar evidencia y responsables después de resultados reales. Prueba de rollback
no incluida: queda pendiente, junto con gestión/rotación/distribución de claves.
No representa certificación ni cobertura completa de CSF.
Referencia: https://www.nist.gov/cyberframework

## Validación realizada

Cinco tests, firma válida/alterada, selección offline de eventos y sintaxis de
Bash/Python. Archivos JSON/CSV leídos; YAML revisado estáticamente, no validado por
Checkov/Actions. Sin conexión a SonarQube, Trivy, Docker, SIEM o AWS; sin despliegues.
