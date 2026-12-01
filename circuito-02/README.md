# Circuito 02: autorización, despliegue y accesos administrativos

Este circuito conecta los ocho elementos de la imagen con una sola historia:
una API permite borrar un proyecto solo a un administrador que sea propietario.
Después del despliegue queremos investigar accesos de una cuenta administrativa
desde un origen no esperado. Son ejercicios originales, locales y con datos ficticios.
No se despliega una API real: se prueba su lógica de dominio y se preparan controles.

```text
NIST: política, responsables y evidencias
  -> OWASP: requisito de autorización y pruebas
  -> SonarQube: revisión estática del código
  -> Checkov: revisión de configuración Kubernetes
  -> Trivy: análisis de imagen y SBOM
  -> logs de autenticación
  -> Elastic o QRadar: investigar accesos que coinciden con una condición
  -> MITRE ATT&CK: contextualizar hipótesis de abuso de cuentas válidas
```

## Lo que podés ejecutar sin servicios externos

Desde esta carpeta:

```bash
bash ejecutar-local.sh
```

Ejecuta cuatro pruebas (rol y pertenencia al objeto) y verifica una detección
offline con eventos sintéticos. Solo se debe señalar prueba-2. Requiere Python 3.
Ni estos tests ni un login inusual demuestran que toda la aplicación sea segura
o que exista compromiso. Identidad/rol deben venir de autenticación validada.

Los eventos tienen fechas FIJAS para reproducibilidad. Antes de probar una ventana
"últimos 15 minutos" en un SIEM hay que escoger un rango histórico apropiado o
generar timestamps actuales en una copia. No incluyen contraseñas ni tokens.

## 1. OWASP: Broken Access Control

Leer 03-owasp/ejercicio.txt y app/autorizacion.py. Las pruebas no solo comprueban
que un admin puede operar: también que no puede operar sobre el objeto de otro.
En una copia, quitar la condición de propiedad debe hacer fallar una prueba.
Referencia: https://top10.owasp.org/

## 2. SonarQube: análisis del mismo código

Con proyecto/servidor SonarQube y scanner ya preparados, desde la RAÍZ del circuito:

```bash
sonar-scanner -Dproject.settings=02-sonarqube/sonar-project.properties \
  -Dsonar.host.url=http://localhost:9000 -Dsonar.qualitygate.wait=true
```

Token por SONAR_TOKEN ya configurado; no pegar credenciales en archivos ni comandos.
localhost presupone servidor local propio; remoto por HTTPS. No se suministra un
servidor ni se ejecutó análisis. No esperamos forzar un hallazgo: una regla de
negocio incorrecta puede pasar análisis estático. Las pruebas de autorización
aportan una comprobación diferente. Quality Gate depende de la política del proyecto.
Referencia: https://docs.sonarsource.com/sonarqube-server/

## 3. Checkov: configuración del despliegue

```bash
checkov -f 01-checkov/deployment.yaml --framework kubernetes
```

El manifiesto usa usuario no root, filesystem de solo lectura, sin privilegios ni
capabilities. Puede haber hallazgos por imagen no fijada por digest, probes, etc.
Es una demostración para analizar, no se ejecuta kubectl apply. El contenedor hace
pruebas y termina, no es un servicio de larga duración: en un entorno real estas
pruebas irían en CI/Job y el Deployment contendría el servidor de la API.
Referencia: https://www.checkov.io/

## 4. Trivy: imagen que contiene exactamente este código

```bash
bash 06-trivy/comandos.sh
```

Construye circuito-02:local y genera reporte de vulnerabilidades y SBOM en una
carpeta privada temporal, anunciada al finalizar. Requiere Docker y Trivy; puede
descargar capas y bases. El script de pruebas locales NO invoca esta etapa.
Código 10 significa hallazgos HIGH/CRITICAL bajo la política; otros errores se
conservan. SBOM es inventario, no certificación. Imagen base móvil por simplicidad:
fijar digest revisado en un pipeline real. El script no publica imágenes.
Referencia: https://trivy.dev/docs/latest/supply-chain/sbom/

## 5. Elastic Security: consulta sobre campos ECS

07-elastic/consulta.kql selecciona autenticaciones exitosas de operador desde
una IP presente y distinta de 192.0.2.10. Es una lista permitida estática, NO ML.
En Discover elegir índices y rango temporal; si se usa una regla custom query,
definir además frecuencia, retrospectiva y supresión según entorno.

eventos-sinteticos.jsonl es una fixture, no un bulk import listo: ingestión,
timestamp y mapeo ECS deben configurarse en una instancia de prueba. No hemos
ingestado eventos ni creado reglas. Campos faltantes impiden coincidencias.
Referencia: https://www.elastic.co/docs/solutions/security/detect-and-alert/

## 6. QRadar: consulta equivalente para investigación

08-qradar/consulta.aql busca usuario normalizado operador, origen distinto del
esperado y marcador login_success en payload durante 15 minutos. Depende del DSM:
QRadar debe extraer usuario/IP del log; importar un JSON no lo garantiza. El
filtro de payload es aproximado y requiere ajuste de rendimiento y log sources.
No crea reglas ni ofensas automáticamente. No ejecutado en QRadar.
Referencia: https://www.ibm.com/docs/en/qradar-on-cloud?topic=aql-query-structure

## 7. MITRE ATT&CK: hipótesis T1078

05-mitre/hipotesis.txt explica por qué investigar posible abuso de cuentas válidas.
Un cambio de IP NO basta para atribuir T1078. Revisar MFA, dispositivo, VPN y
acciones posteriores. No ejecutar ataques para generar datos: las fixtures bastan.
Referencia: https://attack.mitre.org/techniques/T1078/

## 8. NIST CSF 2.0: cerrar el circuito con evidencia

04-nist/seguimiento.csv asigna tareas a GOVERN, IDENTIFY, PROTECT, DETECT, RESPOND
y RECOVER. Todo está inicialmente pendiente; completar con resultados reales,
responsables y decisiones. No es certificación ni cobertura completa de CSF.
El cierre requiere ensayo de recuperación, no solo pasar un escáner.
Referencia: https://www.nist.gov/cyberframework

## Validación y límites

Pruebas locales de autorización y detección ejecutadas. Sintaxis Bash/Python y
formatos CSV/JSON verificados. Manifiesto revisado estáticamente: no validado por
API Kubernetes/Checkov. No se ejecutaron Docker, SonarQube, Trivy, Elastic o QRadar.
No se conectó AWS ni se instalaron herramientas. Sin despliegues ni publicación.
