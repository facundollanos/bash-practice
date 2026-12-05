# Circuito 06: validar subidas de archivos y observar rechazos

Historia: una aplicación recibe JSON pequeños de usuarios. Queremos rechazar
entradas fuera de política, guardar con nombres internos y observar resultados
sin copiar datos de usuarios a logs. Los ocho elementos del laboratorio anterior
se mantienen; además se incluyen métricas y alertas de observabilidad.

## Probar ahora, sin instalar herramientas ni abrir puertos

```bash
cd /home/facundo/personal/automatizaciones-bash/circuito-06
bash ejecutar-local.sh
```

Requiere Python 3 sobre Linux. Ejecuta nueve pruebas y cuatro casos ficticios.
Crea una carpeta privada /tmp/circuito06-XXXXXX con:
- almacenamiento/: un JSON inocuo aceptado, permisos 600 y nombre interno UUID.
- eventos.jsonl: cuatro eventos (uno aceptado, tres rechazados).
- metricas.prom: contadores de los casos procesados.

Cada ejecución es independiente; no acumula otras ejecuciones y no borra carpetas
anteriores. La ruta exacta se imprime al final. No carga datos del usuario ni
sube archivos por red. No crea servidores, clústeres, cuentas o pipelines.

## Qué protege y qué falta

app/subidas.py acepta nombres ASCII acotados y extensión .json, máximo 64 KiB,
JSON UTF-8 sin claves duplicadas/NaN y esquema exacto {"titulo": texto de 1..120
caracteres}. No confía en un Content-Type ni se limita a mirar la extensión.
Guarda contenido canonicalizado con nombre aleatorio; no usa el nombre externo
como ruta. O_EXCL/O_NOFOLLOW y dir_fd restringen la creación final en Linux.

Es una política pequeña de laboratorio, NO endpoint multipart, antivirus, WAF ni
motor de cuarentena. No soporta PDF/ZIP/imágenes. El directorio de almacenamiento
debe ser confiable, precreado y sin escritores ajenos; no se intenta resolver
cualquier carrera en directorios ascendientes. La API real debe imponer el límite
DURANTE la lectura (antes de tener todo en memoria), autenticar, autorizar,
limitar cuotas y servir descargas de manera segura fuera del webroot.

Un título puede contener HTML: el lector debe escapar salida según su contexto.
Archivo aceptado no equivale a archivo benigno. No debe ser ejecutado ni interpretado
como plantilla/código. No hay autorización, descarga HTTP, retención, cuotas o
restauración reales implementadas; quedan como ampliaciones.

## El circuito completo

```text
OWASP: política de subida -> tests Python y SonarQube
-> Checkov: configuración Job -> Trivy: imagen/SBOM
-> guardar entrada válida o rechazar sin escribir
-> logs y métricas sin nombre/contenido
-> Elastic / QRadar + Prometheus / Grafana
-> MITRE: hipótesis con contexto -> NIST: decisiones y evidencias
```

### 1. OWASP

03-owasp/requisitos.txt aplica principios de File Upload Cheat Sheet. Leé la guía
y compará cada requisito con la implementación y sus límites. Tests cubren rutas,
contenido, esquema, tamaño, permisos y almacenamiento sin nombre externo.
https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html

### 2. SonarQube

Desde la raíz del circuito, con servidor, scanner y SONAR_TOKEN ya configurados:

```bash
sonar-scanner -Dproject.settings=02-sonarqube/sonar-project.properties \
  -Dsonar.host.url=http://localhost:9000 -Dsonar.qualitygate.wait=true
```

localhost presupone servidor local; remoto por HTTPS. No se instala ni ejecuta
SonarQube al correr ejecutar-local.sh. Políticas, edición y reglas cambian cobertura.
Un resultado limpio no valida que el filesystem externo cumpla los supuestos.
https://docs.sonarsource.com/sonarqube-server/

### 3. Checkov

```bash
checkov -f 01-checkov/deployment.yaml --framework kubernetes
```

Pese al nombre del archivo, kind es Job de pruebas, no Deployment del servidor.
No se ejecuta kubectl apply. El Job monta /tmp escribible con límite porque los
tests crean archivos temporales y deja raíz de solo lectura. Puede haber hallazgos,
como imagen no fijada por digest. No se promete pasar todas las políticas.
https://www.checkov.io/

### 4. Trivy

Desde la raíz del circuito:

```bash
docker build -f 06-trivy/Dockerfile -t circuito-06:local .
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 10 circuito-06:local
trivy image --format cyclonedx --output /tmp/circuito06-sbom.json circuito-06:local
```

Comandos independientes, con Docker/Trivy disponibles. Pueden descargar capas y
bases. La imagen solo contiene código/tests y ejecuta tests; no abre un servidor.
Fijar un digest de imagen base revisado para reproducibilidad real. Vulnerabilidades
detectadas devuelven 10; SBOM es inventario, no certificación.
https://trivy.dev/docs/latest/supply-chain/sbom/

### 5. Elastic Security

07-elastic/consulta.kql selecciona upload_validation con outcome failure.
Requiere ingestión JSONL y mapeo ECS. Los eventos de la simulación tienen hora UTC
actual, pero importar el archivo no equivale a configurar una regla de alertas.
Elegir índices, rango temporal, frecuencia, umbral y supresión según el entorno.
No ingesta ni modifica plataformas remotas automáticamente.
https://www.elastic.co/docs/solutions/security/detect-and-alert/

### 6. QRadar

08-qradar/consulta.aql busca upload_rejected en el payload en los últimos 30 minutos.
Consulta de investigación, no regla de correlación ni offense automática. Ajustar
DSM/log source y QIDs; el JSONL no configura extracción automática de campos.
No tomar un rechazo aislado como prueba de ataque.
https://www.ibm.com/docs/en/qradar-on-cloud?topic=aql-query-structure

### 7. MITRE ATT&CK

T1505.003 (Web Shell) aporta contexto: cargas inseguras en un lugar ejecutable
pueden contribuir a persistencia. Este circuito no genera código malicioso ni
explota servicios. Un rechazo solo describe una política aplicada; no prueba
web shell ni cubre la detección de la técnica. Correlacionar escrituras, procesos
y tráfico con fuentes apropiadas antes de atribuir una intrusión.
https://attack.mitre.org/techniques/T1505/003/

### 8. NIST CSF 2.0

04-nist/controles.csv relaciona las seis funciones con tareas/evidencias.
Completar responsables, resultados reales y recuperación; no confundir el CSV con
un programa implementado o certificación. Todo comienza pendiente.
https://www.nist.gov/cyberframework

## Observabilidad: métricas de una simulación finita

El archivo metricas.prom contiene contadores acotados por result/reason, sin
nombres originales, títulos, usuarios o rutas. Muestra 1 aceptado y 3 rechazados.
No es un exportador que mida actividad real. Si se vuelve a servir el mismo
archivo, los valores no cambian y rate dará cero. Por eso el dashboard y alerta
usan TOTALES acumulados de esa ejecución, no tasas ni ventanas engañosas.

Opcional: servir SOLO esas métricas con Python, sin exponer almacenamiento/logs:

```bash
python3 observabilidad/servir-metricas.py /tmp/circuito06-XXXXXX/metricas.prom
```

Reemplazar XXXX por la carpeta real. Escucha únicamente 127.0.0.1:8016 y ruta
/metrics. Otro terminal puede consultar curl http://localhost:8016/metrics.
Ctrl+C para detener. No usar con métricas reales sensibles ni como servidor de
producción. Los archivos están fijados por argumento, no por la URL del cliente.

Con Prometheus BINARIO instalado en el mismo host, en otro terminal:

```bash
cd observabilidad
promtool check rules alertas.yml
prometheus --config.file=prometheus.yml --web.listen-address=127.0.0.1:9096 --storage.tsdb.path=/tmp/circuito06-tsdb
```

El path de TSDB escribe datos locales; usarlo solo para esta práctica. Cambiar ruta
si ya contiene datos ajenos. Este ejemplo NO levanta Compose ni usa automáticamente
el Prometheus del circuito-05. Dentro de un contenedor, 127.0.0.1 no apunta al host:
se requiere adaptar redes/targets de forma explícita.

Consulta: sum(practica_uploads_total{result="failure"}). La alerta didáctica exige
3 rechazos acumulados por 10s; se mantiene activa mientras se sirva ese mismo total.
No incluye Alertmanager ni envíos a correo/Slack. Un archivo sin cambios sigue
siendo scrapeable aunque la aplicación real haya terminado: up NO es salud de uploads.

observabilidad/dashboard.json se puede importar en Grafana. Referencia datasource
UID prometheus-subidas. observabilidad/grafana-datasource.yml es provisioning para
Grafana NATIVO en el mismo host, donde 127.0.0.1:9096 alcanza al Prometheus anterior.
Instalarlo en el directorio de provisioning de esa instancia requiere hacerlo según
su instalación, no se copia automáticamente. En Grafana Docker la URL necesita
la dirección de red accesible correspondiente; no usar localhost sin adaptar.
También podés editar el datasource de ambos paneles al importar en tu instancia.

## Qué se verificó

Nueve tests reales de Python, simulación con lectura de JSONL y un único archivo
almacenado con permisos privados, sintaxis Bash/Python y lectura YAML/JSON/CSV.
No se arrancó el exportador HTTP ni Prometheus/Grafana; no se ejecutaron promtool,
Checkov, Trivy, SonarQube, Docker, Kubernetes o los SIEM. Validar con las herramientas
correspondientes antes de afirmar que el circuito externo funciona.
