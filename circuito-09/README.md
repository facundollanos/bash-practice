# Circuito 09: permisos mínimos y denegación por defecto

Objetivo: comprobar que un usuario pueda hacer SOLO las operaciones autorizadas
sobre recursos del alcance correcto. Todo usa datos ficticios en memoria.

## Empezá por este comando

```bash
cd /home/facundo/personal/automatizaciones-bash/circuito-09
bash ejecutar-local.sh
```

Requiere Python 3, sin dependencias externas. Ejecuta doce pruebas y seis decisiones
simuladas. Guarda eventos.jsonl y metricas.prom en /tmp/circuito09-XXXXXX privado.
No crea usuarios reales, no inicia sesión y no modifica permisos de tu Linux,
AWS, Kubernetes, GitHub o aplicaciones. No abre puertos al correr las pruebas.

## La historia, antes de las herramientas

Tenemos tres roles y recursos que pertenecen a una organización y un propietario.
Esta es la política explícita DEL EJERCICIO:

| Rol | Leer | Crear | Borrar |
|---|---|---|---|
| lector | Solo recursos propios de su organización | No | No |
| editor | Solo recursos propios de su organización | Sí, a su nombre | Solo los propios |
| admin | Cualquier recurso de su organización | Sí, a su nombre | Cualquiera de su organización |

Nadie cruza la frontera de organización. Estar inactivo, tener rol desconocido o
pedir una acción no implementada implica denegación. Admin no significa acceso
global y cambiar_roles no está implementado, ni siquiera para admin.

Los seis casos simulados son:
1. Lector lee su recurso: permitido.
2. Lector lee el recurso de otro: denegado.
3. Editor solicita crear: permitido por la política.
4. Admin pide cambiar_roles: denegado por acción no implementada.
5. Admin intenta borrar en otra organización: denegado.
6. Editor intenta borrar el recurso de otro: denegado.

Resultado esperado: 2 allowed y 4 denied. La simulación solo consulta decisiones;
los tests sí ejercitan crear/borrar sobre diccionarios ficticios y verifican que
las denegaciones no cambien los datos.

## Seguí estos archivos

1. app/permisos.py: autorizar() decide; crear_recurso()/borrar_recurso() aplican la
   decisión antes de escribir. Si se deniega, el almacen queda intacto.
2. pruebas/test_permisos.py: prueba casos permitidos y, especialmente, los denegados.
3. simular_accesos.py: produce evidencia sin usuarios, títulos ni organizaciones.

IdentidadVerificada es una dataclass de contexto CONFIABLE SIMULADO. No verifica
JWT, contraseñas, sesiones ni firma de nada. No construirla con rol enviado por
el navegador: la API real debe autenticar y cargar roles vigentes del lado servidor.
Los atributos son congelados para evitar mutaciones accidentales, no como frontera
criptográfica ni defensa contra código arbitrario dentro del mismo proceso.

crear_recurso solo admite titulo y asigna propietario/organización desde contexto.
Un payload con rol=admin se rechaza y no modifica el almacen. Los motivos son un
conjunto acotado interno, no mensajes con datos del cliente. En una API decidir
qué motivo exponer y si usar 403/404 sin filtrar existencia de recursos.

No hay endpoint HTTP, revocación de sesiones, MFA, almacenamiento persistente,
control de concurrencia, herencia de roles ni cache de permisos. No es una librería
de autorización lista para producción. DAST requeriría una API propia instrumentada.

## Circuito completo

```text
OWASP define política -> tests y SonarQube revisan decisiones
-> Checkov revisa configuración de ejecución -> Trivy revisa componentes
-> decisiones de acceso generan eventos/métricas
-> Elastic / QRadar y Prometheus / Grafana observan
-> MITRE aporta hipótesis -> NIST asigna responsables y evidencia
```

### 1. OWASP

03-owasp/requisitos.txt: denegar por defecto, verificar cada operación y no aceptar
atributos privilegiados del cliente. No confundir autenticación (quién sos) con
autorización (qué podés hacer). Un test del botón de UI no protege el backend.
https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html

### 2. SonarQube

Desde la raíz del circuito, con servidor/scanner y SONAR_TOKEN preparados:

```bash
sonar-scanner -Dproject.settings=02-sonarqube/sonar-project.properties \
  -Dsonar.host.url=http://localhost:9000 -Dsonar.qualitygate.wait=true
```

localhost para servidor propio local; remoto por HTTPS. Un scanner no conoce por
sí solo nuestra matriz de negocio: los tests de denegación cubren otro aspecto.
No se ejecuta SonarQube al correr el script local ni se promete un Quality Gate limpio.
https://docs.sonarsource.com/sonarqube-server/

### 3. Checkov y Kubernetes RBAC

```bash
checkov -f 01-checkov/job.yaml --framework kubernetes
checkov -f 01-checkov/role.yaml --framework kubernetes
```

El Job ejecutaría tests sin privilegios ni token de ServiceAccount. Role es un
segundo ejemplo, independiente: solo get/list pods en namespace circuito09; no
permite secrets, delete ni comodines. No hay RoleBinding: no concede acceso a una
identidad por sí solo. Kubernetes RBAC controla recursos del clúster, NO los roles
lector/editor/admin de nuestro dominio Python. No aplicar manifiestos para esta
práctica. Pueden surgir hallazgos adicionales, como imagen sin digest.
https://www.checkov.io/

### 4. Trivy

Con Docker/Trivy disponibles, desde la raíz:

```bash
docker build -f 06-trivy/Dockerfile -t circuito-09:local .
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 10 circuito-09:local
trivy image --format cyclonedx --output /tmp/circuito09-sbom.json circuito-09:local
```

Comandos separados, 10 ante hallazgos de la política. Pueden descargar capas/bases.
Imagen para pruebas, no API. Fijar digest base revisado para reproducibilidad.
SBOM no certifica la lógica de permisos y no sustituye tests de autorización.
https://trivy.dev/docs/latest/supply-chain/sbom/

### 5. Elastic Security y 6. QRadar

07-elastic/consulta.kql selecciona authorization_check con outcome failure.
08-qradar/consulta.aql busca authorization_denied en el payload de 30 minutos.
Ambas requieren ingestión y normalización/DSM; no se configuran automáticamente.
No son reglas activadas ni crean ofensas, cuentas o bloqueos. Usuarios legítimos
también pueden recibir denegaciones: investigar frecuencia, cambios y contexto.
Fixtures con fecha actual UTC; elegir rango temporal correspondiente.
https://www.elastic.co/docs/solutions/security/detect-and-alert/
https://www.ibm.com/docs/en/qradar-on-cloud?topic=aql-query-structure

### 7. MITRE ATT&CK

T1098 Account Manipulation contextualiza abuso de cambios de cuentas/roles.
Una denegación NO demuestra T1098 y este circuito no registra modificaciones
reales de cuentas. Para investigarlo hacen falta fuentes de cambios, actor,
aprobación, sesión y eventos correlacionados. No se simula un ataque real.
https://attack.mitre.org/techniques/T1098/

### 8. NIST CSF 2.0

04-nist/controles.csv relaciona seis funciones con políticas, pruebas y revisión
periódica. Completar con responsables/resultados reales. Todo inicia pendiente:
el CSV no es certificación ni implementación completa de gobierno de accesos.
https://www.nist.gov/cyberframework

## Observabilidad opcional

El archivo metricas.prom es un snapshot GAUGE de seis casos, no tráfico real.
No usar rate para interpretar esos valores como accesos por segundo. No tiene
usuarios o recursos como labels. El mismo archivo sigue dando 2/4 al repetir scrapes.

Opcional, con la carpeta real que imprime el script:

```bash
python3 observabilidad/servir-metricas.py /tmp/circuito09-XXXXXX/metricas.prom
```

Solo /metrics en 127.0.0.1:8019, sin exposición de eventos/almacen; Ctrl+C para salir.
Con Prometheus BINARIO en el mismo host:

```bash
cd observabilidad
promtool check rules alertas.yml
prometheus --config.file=prometheus.yml --web.listen-address=127.0.0.1:9099 --storage.tsdb.path=/tmp/circuito09-tsdb
```

La ruta TSDB debe ser dedicada, sin datos ajenos. La alerta se activa con cuatro
casos denegados durante 10s y permanece activa mientras se sirva ese snapshot;
no es detección de anomalías ni incluye Alertmanager/notificaciones.
Dashboard JSON con datasource UID prometheus-permisos. YAML de datasource para
Grafana NATIVO en el mismo host; no se instala automáticamente. En Docker adaptar
red/URL: localhost pertenece a cada contenedor. Elegir datasource correcto al importar.

## Verificación realizada

Doce pruebas Python reales, simulación, lectura de eventos/métricas y control de
que no se registren usuarios/organizaciones; sintaxis Bash/Python y YAML/JSON/CSV.
No se ejecutaron Docker, Kubernetes, scanners, SIEM, Prometheus/Grafana o servidores
HTTP. Esas integraciones quedan preparadas para validarse con cada herramienta.
