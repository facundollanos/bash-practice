# Circuito 07: consultas SQL parametrizadas y búsquedas por propietario

Historia: una API busca un producto por nombre. La entrada puede contener un
apóstrofe legítimo o texto parecido a SQL; debe seguir siendo un VALOR, nunca
convertirse en instrucciones. Además, no debe devolver productos de otro usuario.

## Ejecutar ahora

```bash
cd /home/facundo/personal/automatizaciones-bash/circuito-07
bash ejecutar-local.sh
```

Python 3 con sqlite3 (biblioteca estándar). Diez pruebas reales y cinco casos de
simulación sobre SQLite en memoria, sin base persistente ni conexión remota.
Se crea /tmp/circuito07-XXXXXX con eventos.jsonl y metricas.prom privados.
Resultados esperados: 2 búsquedas con coincidencia, 1 vacía y 2 rechazos de política.
Los casos SQL-like solo se envían a esta base descartable; no se prueban URLs ajenas.

## Leer y entender el código

app/busquedas.py usa:

```python
conexion.execute(consulta, (usuario_autenticado, nombre_exacto))
```

Los ? del SQL representan valores. Para ORDER BY, que necesita un identificador,
usa un mapeo fijo interno nombre/precio; no interpola el texto externo. El driver
maneja los valores, no un escape casero. La búsqueda es exacta: no usa LIKE.

Las pruebas comprueban apóstrofes, cadena SQL-like como dato, segunda sentencia
no ejecutada, tabla intacta, entrada larga, tipo inválido y acceso por propietario.
La identidad es un supuesto: en una API real debe venir de autenticación verificada,
no del nombre enviado por el cliente. Parametrización y autorización son controles
diferentes; el ejemplo necesita ambos. No es un módulo de login ni almacena passwords.

## El circuito y sus ocho elementos

```text
OWASP: requisito SQLi y acceso -> tests + SonarQube
-> Checkov: Job de pruebas -> Trivy: imagen y SBOM
-> consulta parametrizada -> eventos sin SQL/entrada ni productos
-> Elastic/QRadar y Prometheus/Grafana
-> MITRE: investigar con contexto -> NIST: evidencias y respuesta
```

### 1. OWASP

03-owasp/requisitos.txt conecta los tests con SQL Injection Prevention Cheat Sheet.
No se rechazan comillas como defensa principal; O'Reilly funciona. Límites y tipos
ayudan, pero no sustituyen parámetros. No demuestra que todas las consultas de un
sistema estén protegidas ni que los permisos DB sean mínimos. SQLite local no
modela roles/red/TLS de un servidor PostgreSQL o SQL Server.
https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html

### 2. SonarQube

Desde la raíz, con scanner y servidor ya preparados y token por SONAR_TOKEN:

```bash
sonar-scanner -Dproject.settings=02-sonarqube/sonar-project.properties \
  -Dsonar.host.url=http://localhost:9000 -Dsonar.qualitygate.wait=true
```

localhost para servidor local propio, remoto por HTTPS. El f-string del ORDER BY
solo recibe un fragmento fijo del mapeo; si el analizador lo señala, revisar flujo
antes de ignorarlo o tratarlo como vulnerabilidad confirmada. Un reporte limpio no
prueba lógica de autorización correcta. No se ejecutó análisis al crear el circuito.
https://docs.sonarsource.com/sonarqube-server/

### 3. Checkov

```bash
checkov -f 01-checkov/job.yaml --framework kubernetes
```

Solo análisis estático; no hay clúster ni kubectl apply. Job corre tests, no servidor.
Ejemplo no-root, sin token del ServiceAccount y sin privilegios; puede haber hallazgos
como imagen sin digest. No se promete pasar todas las políticas ni validar runtime.
https://www.checkov.io/

### 4. Trivy

Desde la raíz del circuito, con herramientas instaladas:

```bash
docker build -f 06-trivy/Dockerfile -t circuito-07:local .
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 10 circuito-07:local
trivy image --format cyclonedx --output /tmp/circuito07-sbom.json circuito-07:local
```

Comandos separados; hallazgos devuelven 10. Pueden descargar capas/bases.
La imagen solo ejecuta pruebas; no publica puertos. Fijar imagen base por digest
revisado en producción. SBOM inventaría componentes, no prueba prevención de SQLi.
https://trivy.dev/docs/latest/supply-chain/sbom/

### 5. Elastic

07-elastic/consulta.kql selecciona búsquedas rechazadas. Necesita ingestión/mapeo
JSONL; result es un campo propio del ejercicio. Elegir índice y rango temporal,
y definir regla/umbral si se desea alertar. No se configura colector ni regla.
Un texto SQL-like que se trató como dato devuelve empty/success y NO es señalado
como ataque automáticamente. Un rechazo por tamaño/orden tampoco prueba ataque.
https://www.elastic.co/docs/solutions/security/detect-and-alert/

### 6. QRadar

08-qradar/consulta.aql busca search_validation_rejected en payload en 30 minutos.
Es una búsqueda, no correlación ni offense automática. Ajustar DSM, log sources,
QIDs y ventana temporal para tu instancia. No copiar SQL o datos de productos a
payloads para enriquecer detección. JSONL no se importa/configura automáticamente.
https://www.ibm.com/docs/en/qradar-on-cloud?topic=aql-query-structure

### 7. MITRE ATT&CK

05-mitre/hipotesis.txt contextualiza T1190 (Exploit Public-Facing Application).
Aquí no hay aplicación pública ni explotación. Rechazos locales no atribuyen la
técnica. Una investigación real requiere contexto y correlación de varias fuentes.
https://attack.mitre.org/techniques/T1190/

### 8. NIST CSF 2.0

04-nist/controles.csv organiza las seis funciones. Todo queda pendiente hasta tener
resultados y responsables reales, no es certificación ni cobertura completa.
La recuperación de una base real requiere backups y ensayos fuera de esta demo.
https://www.nist.gov/cyberframework

## Observabilidad

Las métricas son un SNAPSHOT de cinco casos, no una aplicación atendiendo tráfico:
practica_search_cases es gauge con result matched/empty/rejected. No usar rate
para interpretar estos valores como consultas por segundo. Si se repite el scrape
los valores siguen iguales; no son pruebas de actividad actual.

Opcional, en otra terminal, usando la carpeta real anunciada por el script:

```bash
python3 observabilidad/servir-metricas.py /tmp/circuito07-XXXXXX/metricas.prom
```

Servidor limitado a /metrics en 127.0.0.1:8017; no sirve el JSONL ni consultas de la
base. Ctrl+C para detener. No es un servidor de producción. No se abre al ejecutar
las pruebas. Con Prometheus BINARIO local (no el contenedor de circuito-05):

```bash
cd observabilidad
promtool check rules alertas.yml
prometheus --config.file=prometheus.yml --web.listen-address=127.0.0.1:9097 --storage.tsdb.path=/tmp/circuito07-tsdb
```

El TSDB escribe datos locales, usar una ruta dedicada sin datos ajenos.
La alerta se activa con 2 casos rechazados sostenidos 10s y sigue activa mientras
se exponga ese snapshot. No incluye Alertmanager ni notificaciones.

Dashboard JSON importable con datasource UID prometheus-busquedas. El YAML de
datasource es provisioning para Grafana NATIVO en el mismo host, no se instala
automáticamente. Para Docker adaptar dirección de red; localhost del contenedor
no apunta al host. Elegir ese datasource en los tres paneles si cambia el UID.
No se despliega Grafana ni se garantiza renderizado sin probar en su versión.

## Validación y pendientes

Diez tests reales, simulación y lectura de JSONL/métricas, sintaxis Bash/Python y
formatos YAML/JSON/CSV. Se verifica que logs no incluyen SQL/entradas/usuarios.
No se arrancaron servidores HTTP, Docker, Kubernetes, Prometheus, Grafana, SonarQube,
Checkov, Trivy o SIEM. Sus configuraciones requieren validación con esas herramientas.
Para DAST (ZAP) haría falta agregar una API HTTP de prueba; no está implementada aquí.
