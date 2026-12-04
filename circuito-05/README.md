# Circuito 05: seguridad + observabilidad de una API Python

Incluye los ocho elementos anteriores y agrega Prometheus + Grafana. HTTP real
con biblioteca estándar de Python y métricas con el cliente oficial prometheus-client.
Este servidor es de laboratorio, no servidor HTTP para producción.

## Pruebas locales sin Docker

```bash
bash ejecutar-local.sh
```

Prueba rutas y el handler HTTP con un socket simulado, sin abrir puertos.
Dos pruebas del cliente Prometheus se omiten si falta la dependencia. Para
habilitarlas, preparar un entorno virtual e instalar requirements.txt:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
bash ejecutar-local.sh
```

No se instaló la dependencia al crear el laboratorio. El rango de requirements
es de práctica; fijar versión/hash revisados para un build reproducible.

## Arrancar el circuito (requiere Docker Compose v2)

Desde esta carpeta:

```bash
bash preparar-entorno.sh
docker compose up --build -d --wait
```

El primer comando genera una contraseña aleatoria solo para Grafana y crea .env
privado; no lo sobrescribe ni lo sube a Git. Si ya existe no se regenera.
No se ejecutaron esos comandos al preparar el circuito. Las imágenes Prometheus
y Grafana usan latest por comodidad: son móviles, no configuración de producción.
Podés fijar imágenes por digest con PROMETHEUS_IMAGE y GRAFANA_IMAGE en .env.
El runtime Docker puede mostrar variables en inspect: evitar compartir sus dumps.

Direcciones publicadas únicamente en loopback IPv4:
- API: http://localhost:8005/health
- Métricas: http://localhost:8005/metrics
- Prometheus: http://localhost:9095
- Grafana: http://localhost:3005, usuario admin, contraseña en .env local.

La contraseña se pasa como variable de entorno para simplificar la práctica;
para despliegue real evaluar secrets/archivos, autenticación y TLS.
La API no sirve archivos del disco y solo responde GET. /fail genera 500
intencional; /work agrega una espera de 50ms. No enviar datos reales.

Prometheus dentro de Compose consulta api:8000, NO localhost:8005. Grafana consulta
prometheus:9090. Los puertos 8005/9095/3005 pertenecen al host. Un label route nunca
incluye IDs o query strings; nombres acotados /health, /work, /fail y other.
Las peticiones /metrics no incrementan el contador de negocio.

## Generar observaciones y consultarlas

Desde la carpeta padre automatizaciones-bash:

```bash
bash 34-generar-trafico-local.sh 8005 20
bash 32-revisar-targets-prometheus.sh http://localhost:9095 api-practica
bash 33-consultar-promql.sh http://localhost:9095 'app_http_requests_total'
bash 33-consultar-promql.sh http://localhost:9095 'sum(rate(app_http_requests_total{route=~"/work|/fail"}[1m]))'
```

Esperar muestras de antes y después del tráfico. rate necesita al menos dos;
la ventana 1m mira hacia atrás, no predice. Repetir el comando de tráfico cuando
quieras observar cambios. El dashboard se provisiona automáticamente con cuatro
paneles: velocidad, porcentaje de errores, p95 y salud del scrape. p95 es estimación
del histograma y con pocas muestras/no tráfico puede ser poco útil/NaN. El cociente
de errores da NaN si no hay tráfico: no inventamos cero.

## Alertas

observabilidad/alertas.yml define fallos de recolección sostenidos 30s y presencia
de 5xx en la ventana reciente sostenida 15s. Al dejar de generar errores, la
ventana termina desplazándolos. Son umbrales didácticos, no un SLO de producción.
ApiSinRecoleccion no detecta un target borrado de la configuración: ausencia y up=0
son situaciones diferentes. No se despliega Alertmanager: las alertas se ven en
Prometheus, no mandan emails/Slack ni bloquean tráfico automáticamente.

Validación con herramientas ya instaladas:

```bash
promtool check config observabilidad/prometheus.yml
promtool check rules observabilidad/alertas.yml
```

El check config local usa rutas /etc/prometheus propias del contenedor y puede
fallar fuera de él. Para esa validación completa, una vez iniciado:

```bash
docker compose exec prometheus promtool check config /etc/prometheus/prometheus.yml
```

## Los ocho elementos de seguridad

1. **Checkov:** 01-checkov/comandos.txt para Dockerfile y revisión de configuración;
   verificar recursos realmente escaneados, sin asumir que todo Compose está cubierto.
2. **SonarQube:** desde raíz, con servidor y SONAR_TOKEN configurados:
   sonar-scanner -Dproject.settings=02-sonarqube/sonar-project.properties
   -Dsonar.host.url=http://localhost:9000 -Dsonar.qualitygate.wait=true (una línea).
   Servidor remoto por HTTPS. No se instala aquí ni se promete un Quality Gate limpio.
3. **OWASP:** 03-owasp/requisito.txt explica datos sensibles y cardinalidad acotada;
   tests confirman que query y rutas arbitrarias no terminan en logs ni labels.
   Controles específicos, no cobertura completa de OWASP.
4. **NIST:** 04-nist/controles.csv asigna política/evidencia a las seis funciones;
   todos pendientes hasta completar práctica real, no certificación.
5. **MITRE:** 05-mitre/hipotesis.txt distingue errores de disponibilidad de T1499;
   errores 500 NO son prueba de DoS. No se realizan ataques ni pruebas de agotamiento.
6. **Trivy:** 06-trivy/comandos.txt analiza imagen real y genera SBOM; obtener ID
   con docker compose images api. No ejecutado al crear archivos.
7. **Elastic:** 07-elastic/consulta.kql filtra logs http_response con status >=500.
   Hace falta ingesta de stdout Docker y normalización de event/http. No se configura
   colector ni regla; no conecta métricas de Prometheus automáticamente a Elastic.
8. **QRadar:** 08-qradar/consulta.aql busca un patrón de payload. Es dependiente del
   formato/espacios; para producción preferir propiedades DSM/QIDs validados.
   No se configura ingesta ni se crean ofensas.

## Detener

```bash
docker compose down
```

Sin volúmenes persistentes para métricas/estado UI en esta demo: al recrear se
pierde historial y vuelve el dashboard provisionado. Retención Prometheus 2h.
No ejecutar down en otro proyecto por accidente. No eliminar .env si querés
conservar credenciales para la próxima vez.

## Verificación realizada y pendientes

Pruebas de dominio/handler, sintaxis Bash/Python, lectura YAML/JSON, coherencia de
rutas, referencias de dashboard y provisioning. Dos tests de cliente Prometheus
omitidos por dependencia ausente. Este entorno no tiene plugin docker compose:
no se pudo validar Compose mediante su CLI ni arrancar el stack. No se ejecutaron
promtool, Checkov, SonarQube, Trivy ni plataformas SIEM. La integración completa y
renderizado del dashboard quedan pendientes de probar en Docker Compose v2.

Fuentes:
- https://prometheus.github.io/client_python/
- https://prometheus.io/docs/prometheus/latest/configuration/configuration/
- https://prometheus.io/docs/prometheus/latest/querying/api/
- https://grafana.com/docs/grafana/latest/administration/provisioning/
- https://attack.mitre.org/techniques/T1499/
