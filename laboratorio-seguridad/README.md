# Laboratorio: un ejemplo por nombre de la imagen

Carpetas independientes para practicar Checkov, SonarQube, OWASP, NIST, MITRE
ATT&CK, Trivy, Elastic Security y QRadar. AWS tiene un ejemplo adicional en ../aws.
Son ejemplos originales de aprendizaje: no instalaciones ni despliegues completos.
ISC2, DevSecOps e IBM como organización quedaron fuera según lo pedido previamente.

## 1. Checkov: revisar Kubernetes antes de desplegar

```bash
cd 01-checkov
checkov --file deployment.yaml --framework kubernetes
```

El manifiesto restringe privilegios y define recursos. Como práctica, copiá el
archivo a /tmp, cambiá allowPrivilegeEscalation a true y compará los reportes.
Checkov puede señalar otros controles ausentes (probes, imagen por digest, etc.);
no se promete un reporte limpio. La imagen usa etiqueta móvil por simplicidad.
No ejecutar kubectl apply: no es necesario desplegar para analizar.
Requiere Checkov; no se instaló ni ejecutó en este laboratorio.
Referencia: https://www.checkov.io/2.Basics/CLI%20Command%20Reference.html

## 2. SonarQube: analizar código Python

El archivo src/ejemplo.py contiene una función deliberadamente insegura para
análisis y una alternativa con argumentos fijos. NO ejecutar la función insegura.

Con un proyecto SonarQube creado, SonarScanner instalado y un token de análisis
en la variable SONAR_TOKEN, ejecutar desde 02-sonarqube:

```bash
sonar-scanner -Dsonar.host.url=http://localhost:9000
```

El ejemplo presupone un servidor local propio. Para uno remoto usar HTTPS.
No guardar tokens en sonar-project.properties ni pasarlos en la línea de comandos.
Qué detecta depende de versión, lenguaje, edición y quality profile. Un análisis
subido correctamente no bloquea automáticamente el pipeline por Quality Gate;
configurarlo explícitamente, por ejemplo con sonar.qualitygate.wait=true si aplica.
Este laboratorio no levanta un servidor ni ejecutó SonarScanner.
Referencia: https://docs.sonarsource.com/sonarqube-server/analyzing-source-code/analysis-parameters/

## 3. OWASP: probar autorización a objetos

```bash
python3 03-owasp/test_autorizacion.py
```

Tres pruebas: propietario accede, otro usuario no y objeto inexistente no se
expone. Ejercicio relacionado con Broken Access Control del Top 10; no representa
cobertura completa de OWASP. La identidad es un parámetro de prueba: en una API
real debe venir de autenticación validada, no de un campo que el cliente elige.
La decisión de responder 403/404 también se debe definir en la API.
Referencia: https://top10.owasp.org/

## 4. NIST: organizar controles y evidencia

Abrí 04-nist/plan-controles.csv: cada fila relaciona una función de CSF 2.0 con
una tarea y su evidencia. Ejemplo: PROTECT -> revisar configuración con Checkov;
RECOVER -> probar restauración, no simplemente generar el backup.
Es un plan pequeño con todo pendiente. No certifica cumplimiento ni implementa
todas las categorías/subcategorías de CSF. NIST no se instala en un pipeline.
Referencia: https://www.nist.gov/cyberframework

## 5. MITRE ATT&CK: hipótesis de detección

05-mitre/hipotesis.txt relaciona intentos de adivinar contraseñas con T1110.001.
Define qué eventos recolectar, un umbral de práctica, falsos positivos y casos de
prueba. El ID clasifica un comportamiento; no prueba que haya ocurrido un ataque.
No se ejecutan ataques ni intentos de login. Aplicar la misma hipótesis a los dos
SIEM de abajo, entendiendo que sus datos/formas de agrupación pueden diferir.
Referencia: https://attack.mitre.org/techniques/T1110/001/

## 6. Trivy: analizar una imagen y generar SBOM

Desde 06-trivy, con Docker y Trivy disponibles:

```bash
docker build -t practica-seguridad:local .
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 10 practica-seguridad:local
trivy image --format cyclonedx --output /tmp/practica-sbom.json practica-seguridad:local
```

El primer análisis devuelve 10 ante hallazgos bajo la política; no usar && para
encadenar la generación del SBOM si querés hacerla aunque haya hallazgos.
SBOM inventaría, no demuestra seguridad. Construir/analizar puede descargar capas
y bases; no se ejecutaron esos comandos al crear el ejemplo. USER no root es una
medida, no sustituye revisar dependencias, configuración y comportamiento.
Referencia: https://trivy.dev/docs/latest/supply-chain/sbom/

## 7. Elastic Security: regla de umbral

07-elastic/filtro.kql selecciona fallos de autenticación SSH en campos ECS.
regla-threshold.json DOCUMENTA parámetros, NO es JSON importable en su API.
En Elastic Security, crear una regla Threshold, elegir índices donde tus eventos
estén realmente normalizados, pegar el KQL, agrupar por source.ip y host.name,
umbral 5, rango retrospectivo 15 min y ejecución cada 5 min.

Sin ingesta y mapeo ECS de process.name, event.category y event.outcome, no habrá
coincidencias. Ventanas solapadas pueden repetir alertas; ajustar supresión y
revisar licencia/versión. Este laboratorio no ingesta logs ni crea reglas remotas.
Referencia: https://www.elastic.co/docs/solutions/security/detect-and-alert/

## 8. QRadar: consulta AQL de investigación

08-qradar/fallos-ssh.aql agrupa eventos con payload parecido a fallos SSH y suma
eventcount por origen/destino en 15 minutos. Pegar en búsqueda avanzada de Log
Activity de una instancia autorizada. No es una regla de correlación ni crea
ofensas automáticamente. SUM(eventcount) contempla eventos agrupados por QRadar.

El filtro de payload es aproximado y puede ser costoso; para producción usar
log sources y QIDs normalizados/validados para tu DSM. No interpreta correctamente
todos los formatos ni garantiza que destinationip represente el host autenticador.
Validar campos, parsing y performance con datos propios. No ejecutado en QRadar.
Referencia: https://www.ibm.com/docs/en/qradar-on-cloud?topic=aql-query-structure

## Validación local realizada

Se ejecutaron las tres pruebas OWASP, se comprobó la sintaxis de Python sin llamar
la función insegura y se validó formato JSON/CSV. Los archivos Kubernetes y la
configuración Sonar se revisaron estáticamente. No se validaron con Checkov,
SonarScanner, Trivy, Elastic o QRadar: requieren sus herramientas/plataformas.
