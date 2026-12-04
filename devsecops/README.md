# Cinco automatizaciones DevSecOps

## Qué significa buscar vulnerabilidades

Es buscar debilidades que podrían afectar confidencialidad, integridad o
 disponibilidad: datos accesibles por otro usuario, ejecución de comandos,
 dependencias vulnerables o credenciales expuestas, por ejemplo.
Un hallazgo automático es evidencia para investigar, no una demostración de
explotabilidad. Tampoco un resultado sin hallazgos demuestra que todo sea seguro.

Ciclo de trabajo:
1. Definir activo, alcance y entorno de prueba.
2. Ejecutar el control apropiado.
3. Leer evidencia: archivo, línea, paquete, versión, endpoint o regla.
4. Confirmar si aplica, evaluar exposición y priorizar impacto.
5. Corregir la causa y volver a ejecutar el control.
6. Agregar una prueba que evite regresiones cuando corresponda.

## ¿Empiezo por OWASP Top 10?

Sí, es una buena guía de riesgos para aprender; no es un escáner ni una lista
exhaustiva de pruebas. La edición consultada es OWASP Top 10:2025:
https://top10.owasp.org/

Para tu primer recorrido: control de acceso, configuración, cadena de suministro,
inyección y autenticación. Ejemplo de control de acceso: un usuario no debería
poder leer una tarea de otro cambiando su ID en la URL. Eso requiere pruebas
con dos usuarios; estos cinco scripts no lo verifican automáticamente.

Para requisitos verificables y técnicas de prueba, después consultá ASVS y WSTG:
https://owasp.org/www-project-application-security-verification-standard/
https://owasp.org/www-project-web-security-testing-guide/

## Preparación

Los scripts NO instalan herramientas ni cambian el código del proyecto.
Requieren Bash sobre Linux. Las herramientas de análisis pueden consultar
servicios externos y descargar bases de vulnerabilidades.

Para los dos escáneres Python, podés preparar un entorno dedicado:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install bandit pip-audit
```

Instalación de las otras herramientas desde sus fuentes oficiales:
- Gitleaks: https://github.com/gitleaks/gitleaks#installing
- Trivy: https://trivy.dev/
- Docker para ZAP: https://docs.docker.com/engine/install/

Revisá y fijá versiones antes de usarlas en CI. ZAP usa la etiqueta móvil stable
para esta práctica; ZAP_IMAGE permite sustituirla por una imagen fijada por digest.
No se instalaron herramientas ni se descargaron imágenes al crear estos ejemplos.

## 1. SAST Python: Bandit

```bash
bash 01-sast-python.sh /ruta/mi-api/app
```

Busca patrones potencialmente inseguros en código Python sin arrancar la API.
Puede señalar subprocess con shell=True, mecanismos criptográficos inseguros,
etc. No equivale al análisis de flujo de todas las herramientas SAST ni detecta
todos los fallos de autorización o de lógica de negocio.

Reporte: bandit.json. Resultado 0: sin hallazgos según configuración; 1:
hallazgos, aunque otros errores también pueden producir fallo. Revisar salida
y reporte, no interpretar todo código no cero como una vulnerabilidad confirmada.

Documentación: https://bandit.readthedocs.io/en/latest/

## 2. SCA Python: pip-audit

```bash
bash 02-auditar-dependencias.sh /ruta/mi-api/requirements.txt
```

Cruza dependencias con avisos de vulnerabilidades conocidas. Trabajá con un
requirements confiable y versiones resueltas/fijadas para reproducibilidad.
Resolver dependencias puede requerir procesar metadatos o construir paquetes;
no ejecutar sobre proyectos desconocidos fuera de un entorno aislado.
No actualiza paquetes automáticamente. Una dependencia vulnerable requiere
revisar versión afectada, uso real y actualización disponible.

Reporte: pip-audit.json. 0: sin vulnerabilidades conocidas encontradas; 1:
hallazgos o error, a distinguir por el reporte y los mensajes.
Documentación: https://github.com/pypa/pip-audit

## 3. Secret scanning: Gitleaks

```bash
bash 03-detectar-secretos.sh /ruta/raiz-del-repositorio
```

Busca patrones de secretos en el historial Git disponible. No incluye archivos
sin commit ni historial que no se haya descargado: en Actions, checkout con
fetch-depth: 0 para disponer del historial accesible de la clonación.
Si detectás una credencial real expuesta, revocala o rotala; borrar la línea no
invalida la credencial ni elimina las copias del historial.

Reporte: gitleaks.json, con secretos redactados. 10: hallazgos; otros códigos
pueden indicar errores de ejecución. Requiere una versión con subcomando git.
Documentación: https://github.com/gitleaks/gitleaks

## 4. Imagen: Trivy

```bash
bash 04-auditar-imagen.sh mi-api:prueba
```

Analiza vulnerabilidades conocidas de paquetes de la imagen, filtradas a HIGH
 y CRITICAL. No comprueba tu API funcionando ni cubre todas las configuraciones.
Puede descargar la imagen y la base de vulnerabilidades. Para aprender podés
construir una imagen de tu propio proyecto antes del análisis.

Reporte: trivy.json. 10: hallazgos bajo esta política; otros códigos no cero:
error de herramienta. Para corregir: revisar paquete, actualizar imagen base o
 dependencia, reconstruir y volver a analizar. No modificar un contenedor a mano.
Documentación: https://trivy.dev/docs/latest/

## 5. Web en ejecución: ZAP Baseline

```bash
bash 05-web-zap-baseline.sh http://localhost:8000
```

Usar una aplicación propia o autorizada, preferentemente en un entorno de prueba.
Baseline explora enlaces y evalúa respuestas mediante reglas pasivas; no ejecuta
el escáner activo. Puede detectar headers o cookies problemáticos, por ejemplo.
Aun siendo pasivo el análisis, la exploración genera peticiones reales.
Una ruta /metrics sola aporta poca superficie: es mejor una web de práctica.
No configura autenticación ni garantiza cobertura de rutas, SPAs o APIs.

Requiere Docker Engine en Linux: --network host comparte la red del host.
Guarda reporte.html y reporte.json. La carpeta se monta con permisos del usuario
actual; si la imagen elegida requiere ajustes de permisos, revisar sus logs.

Códigos propios de ZAP: 0 sin WARN/FAIL; 1 al menos un FAIL; 2 WARN sin FAIL;
3 error de ejecución. Por defecto las alertas se clasifican como WARN.
El script conserva esos códigos: un 2 también hace fallar un paso de Actions.
No usamos || true ni -I para esconder alertas.

Documentación: https://www.zaproxy.org/docs/docker/baseline-scan/

## Reportes y Actions

Cada ejecución crea una carpeta privada nueva en reportes/, ignorada por Git.
REPORT_DIR permite elegir otra ubicación. Conserva codigo-salida.txt cuando la
herramienta termina; errores previos de validación no generan necesariamente reporte.
No publicar reportes automáticamente: pueden contener rutas, código o datos de la web.

```yaml
- name: SAST Python
  run: bash automatizaciones-bash/devsecops/01-sast-python.sh app
```

Ese paso presupone que Bandit ya fue instalado en el runner. Lo mismo aplica a
cada herramienta: el script es reutilizable, no instala su entorno.
La política de bloqueo es una decisión del equipo; documentar excepciones con
motivo y vencimiento, no ocultar todos los errores para que pase el pipeline.

## Orden de práctica

Primero Bandit sobre código tuyo; después pip-audit, Gitleaks, Trivy y ZAP.
Elegí un hallazgo y escribí: qué encontró, cómo lo confirmaste, qué impacto tiene,
qué corregiste y cómo verificaste la corrección. Eso vale más que acumular alertas.

## Validación realizada

Sintaxis bash -n y pruebas de argumentos, propagación de códigos y creación de
reportes con dobles locales de herramientas. No se ejecutaron escáneres reales,
no se instaló software y no se enviaron peticiones a aplicaciones.

## Nuevos ejemplos: 06 a 08

### 06. Checkov: infraestructura como código

```bash
bash 06-checkov-iac.sh /ruta/infra terraform
bash 06-checkov-iac.sh /ruta/manifiestos kubernetes
```

También admite dockerfile y github_actions. Requiere Checkov instalado; por
 ejemplo, en un entorno virtual dedicado: python -m pip install checkov.
No aplica infraestructura ni descarga módulos externos de Terraform; por ello
la cobertura de esos módulos puede quedar incompleta. Guarda checkov.json y el
código de salida original. 0 indica que pasó según la configuración efectiva;
un fallo puede ser incumplimiento de políticas o error de ejecución: leer el
reporte y stderr. No equivale a una certificación de seguridad. Checkov puede
leer configuración propia del proyecto; revisala para conocer exclusiones.
Documentación: https://www.checkov.io/2.Basics/CLI%20Command%20Reference.html

### 07. Permisos de archivos

```bash
bash 07-auditar-permisos.sh /ruta/proyecto
```

Busca archivos y carpetas con escritura para otros y archivos SUID/SGID. No cambia
permisos, sigue enlaces ni cruza sistemas de archivos. Guarda listas delimitadas
por NUL y una versión de texto con rutas escapadas. Una coincidencia no implica
una vulnerabilidad: /tmp, por ejemplo, suele permitir escritura y usar sticky bit.
Revisar propietario, sticky bit, necesidad real y contexto. No inspecciona ACL,
capabilities ni permisos de todos los directorios ascendientes.
Códigos: 0 sin coincidencias, 1 coincidencias, 2 inspección incompleta.
Requiere GNU find y realpath. No necesitás sudo salvo que el alcance lo requiera.

### 08. Vencimiento de certificado local

```bash
bash 08-comprobar-certificado.sh /ruta/certificado.pem 30
```

Requiere OpenSSL. Lee el primer certificado X.509 del archivo PEM y avisa si ya
venció o vencerá dentro de 30 días. No introducir una clave privada. No realiza
conexiones, no renueva certificados y no evalúa cadena de confianza, hostname,
revocación ni fecha de inicio de validez. Sirve como control de vencimiento,
no como auditoría TLS completa. Guarda metadatos del certificado en un reporte.
Códigos: 0 fuera del umbral, 1 alerta, 2 error de lectura, 64 argumentos inválidos.
Documentación: https://docs.openssl.org/3.0/man1/openssl-x509/

### Verificación de esta tanda

Los seis scripts nuevos pasaron bash -n. Se probaron respaldo y extracción,
rechazo de destino dentro del origen, descarga con curl simulado (hash correcto,
incorrecto y fallo de red), bloqueo concurrente y propagación de errores,
permisos con archivos temporales y certificados generados localmente con OpenSSL.
Checkov se verificó con un doble de herramienta, no con un análisis real.
No se descargaron archivos de Internet ni se modificaron servicios.

## Nuevos ejemplos: 09 a 11

### 09. Analizar scripts con ShellCheck

```bash
bash 09-shellcheck.sh /ruta/scripts
```

Requiere shellcheck instalado (https://www.shellcheck.net/). Analiza archivos .sh
 y .bash sin ejecutarlos, excluyendo .git, .venv y node_modules. Puede encontrar
expansiones sin comillas, errores de shell y construcciones problemáticas.
No es una auditoría completa de seguridad. Las fuentes externas no se analizan
 automáticamente: pueden aparecer avisos sobre source, a revisar según contexto.
Guarda shellcheck.json y conserva el código de salida de la herramienta.
No reescribe archivos. Una carpeta sin scripts se considera entrada inválida.

### 10. Revisar nombres sensibles en Git

```bash
bash 10-archivos-sensibles-git.sh /ruta/raiz/repositorio
```

Consulta el índice de Git: detecta candidatos como .env, claves, certificados y
estado de Terraform, incluidos archivos preparados sin commit. Excluye ejemplos
.env.example/.sample/.template. Solo analiza patrones de NOMBRE, no contenido ni
historial. Un certificado PEM público puede estar versionado legítimamente;
un secreto en configuracion.py puede pasar inadvertido. Complementa Gitleaks,
no lo reemplaza. Informa rutas sin imprimir su contenido. No borra archivos ni
los saca de Git. Si hay credenciales reales expuestas, revocar o rotar.
Salida 0 sin candidatos y 1 con candidatos; otros fallos requieren revisar stderr.

### 11. Comprobar integridad de artefactos

Generá un manifiesto en un entorno confiable; ejemplo:

```bash
(cd /ruta/artefactos && sha256sum app.zip config.json > SHA256SUMS)
bash 11-verificar-manifiesto.sh /ruta/artefactos/SHA256SUMS /ruta/artefactos
```

Requiere sha256sum y realpath (GNU/Linux). Compara archivos con hashes esperados,
registra coincidencias y conserva el código original de sha256sum. Archivos
faltantes, hashes diferentes o formato inválido hacen fallar la comprobación.
No comprueba archivos que el manifiesto no enumera y sigue enlaces simbólicos.
El manifiesto debe ser confiable: puede referenciar rutas absolutas o con ..;
no usar manifiestos desconocidos. SHA256 demuestra coincidencia con el manifiesto,
no autenticidad del publicador. Si alguien altera ambos, necesitás otra raíz de
confianza, por ejemplo una firma verificada. No ejecuta ni cambia los artefactos.

### Validación de esta tanda

Sintaxis de los seis scripts y pruebas con repositorios Git temporales, logs de
texto y manifiestos SHA256 reales. Se verificaron códigos de éxito y error con
dobles locales de curl y ShellCheck. No se realizaron consultas HTTP reales ni
se instaló ShellCheck. No se cambiaron repositorios de trabajo del usuario.

## Tanda inspirada en análisis y monitoreo defensivo: 12 a 14

Ejercicios originales basados en temas de los libros, no copias de sus ejemplos.

### 12. Headers HTTP

```bash
bash 12-revisar-headers.sh https://tu-web.example/
```

Requiere curl, awk y grep. Hace GET y descarta body. Guarda headers, que pueden
incluir cookies: mantener privado el reporte. No sigue redirecciones; exige 2xx.
Revisa presencia no vacía de CSP, X-Content-Type-Options, Referrer-Policy y HSTS
solo cuando la URL es HTTPS. No valida semántica de políticas: un header presente
puede ser inseguro y CSP puede no aplicar a una API sin documentos HTML.
Salida 1 si faltan headers de esta política didáctica; 2 por respuesta no 2xx;
errores de curl conservan su código. No configura autenticación ni corrige nada.
Usar solo URLs propias o autorizadas; no incluir secretos en la URL.
Referencia: https://curl.se/docs/manpage.html

### 13. Configuración efectiva del cliente SSH

```bash
bash 13-revisar-cliente-ssh.sh mi-servidor
bash 13-revisar-cliente-ssh.sh practica ./ssh_config_prueba
```

Requiere OpenSSH. ssh -G muestra la configuración resultante de Host/Match sin
abrir una sesión SSH. Usar configuración confiable: Match exec puede ejecutar
comandos locales y CanonicalizeHostname puede generar consultas DNS.
Revisa StrictHostKeyChecking (acepta yes/true y ask en esta política) y forwarding
de agente/X11 activados. accept-new se señala para revisión, no significa
vulnerabilidad confirmada. No prueba autenticación ni evalúa sshd del servidor.
El reporte puede incluir usuarios, hosts, rutas y comandos de proxy: no compartir
sin revisarlo. Devuelve 1 ante coincidencias y 0 sin ellas; otros errores deben
interpretarse según stderr. No cambia configuraciones ni lee claves privadas.
Referencia: https://man.openbsd.org/ssh

### 14. Fallos de autenticación OpenSSH

```bash
bash 14-contar-fallos-ssh.sh /ruta/auth.log 5
```

Analiza logs de texto habituales de sshd con Failed password o Failed publickey,
extrae dirección tras from y cuenta ocurrencias. No cambia firewall ni bloquea IPs.
No acepta automáticamente journal JSON o logs de otras aplicaciones. Procesa todo
el archivo: no equivale a "cinco fallos por minuto". Un resultado vacío también
puede significar que el formato no coincide. Correlacionar con éxitos de login,
ventana temporal y contexto; usuarios legítimos también pueden equivocarse.
Devuelve 1 si alguna dirección alcanza el umbral; 0 si no. Guarda conteos y alertas.
Requiere awk y sort; los reportes contienen direcciones que pueden ser sensibles.

### Validación de esta tanda

Los seis scripts pasaron bash -n. Se probaron inventario y logs reales de prueba,
baseline con ss simulado, headers con curl simulado y configuración local con
ssh -G (sin conexiones SSH). No se consultaron webs ni escanearon redes.

## Tanda con variables descriptivas: 15 a 17

### 15. Trivy para configuraciones

```bash
bash 15-trivy-configuracion.sh /ruta/infra
```

Requiere Trivy. Revisa configuraciones soportadas (Terraform, Kubernetes,
Dockerfiles, entre otras), filtrando HIGH/CRITICAL. Puede descargar checks.
No aplica infraestructura ni corrige archivos. 10 indica hallazgos bajo esta
política; otros errores requieren leer stderr. Configuraciones y exclusiones
locales pueden afectar la cobertura. Es complementario o alternativo a Checkov,
no prueba de cobertura total. Reporte: trivy-configuracion.json.
Referencia: https://trivy.dev/docs/latest/

### 16. Verificar certificado contra una CA y un hostname

```bash
bash 16-validar-confianza-certificado.sh servidor.pem ca-confiable.pem api.example.com
# Si la cadena necesita intermedios:
bash 16-validar-confianza-certificado.sh servidor.pem ca-confiable.pem api.example.com intermedios.pem
```

Requiere OpenSSL 3.x. Usa únicamente el archivo de CA indicado, comprueba cadena,
fechas, propósito sslserver y nombre DNS. No abre conexiones ni valida que el
servidor esté sirviendo ese certificado. La CA debe ser confiable por otro medio:
aceptar una CA arbitraria elimina el valor de esta comprobación. El certificado
final debe ser el primero/único del archivo servidor.pem. No comprueba revocación,
algoritmos negociados ni renovación. No usar IP en lugar de hostname DNS en este
 ejemplo (se necesitaría -verify_ip). Conserva salida y código de OpenSSL.
Referencia: https://docs.openssl.org/3.0/man1/openssl-verify/

### 17. Revisar permisos de una clave privada

```bash
bash 17-revisar-permisos-clave.sh "$HOME/.ssh/id_ed25519"
```

Revisa metadatos: propietario actual, lectura para propietario, ausencia de
permisos de grupo/otros y bits especiales. No lee ni copia contenido, no cambia
permisos y rechaza enlaces. 400 y 600 pasan esta política. No demuestra que el
archivo contenga una clave, no inspecciona ACL, directorios ascendientes,
cifrado de clave ni otros accesos de usuarios privilegiados. 1 ante hallazgos.
Requiere GNU stat. No ejecutar con sudo para revisar una clave de tu usuario:
cambiaría el UID esperado. Reporte privado en permisos.txt.

### Validación de esta tanda

Sintaxis bash -n en los seis scripts; JSON y ejecución paralela con archivos de
prueba, permisos sobre archivos temporales y certificados locales reales con
OpenSSL. Se probaron curl y Trivy con dobles locales: sin peticiones HTTP ni
análisis Trivy real. No se instalaron herramientas ni se modificaron claves.

## Tanda con variables descriptivas: 18 a 20

### 18. Revisar cambios preparados en Git

```bash
bash 18-revisar-cambios-preparados.sh /ruta/repositorio
```

Requiere Git. git diff --cached --check señala marcadores de conflicto introducidos
y errores de espacios en cambios preparados según configuración Git. También
consulta entradas unmerged del índice. No cambia el repositorio ni detecta todas
las vulnerabilidades. No revisa cambios sin preparar ni contenido sin cambios.
Es control de higiene para complementar CI; puede bloquear por espacios finales.
Conserva el código de git diff y señala conflictos del índice. El reporte puede
contener líneas de código o secretos: no se imprime automáticamente ni se publica.

### 19. Inspeccionar TAR antes de extraer

```bash
bash 19-inspeccionar-tar.sh respaldo.tar.gz
```

Requiere Python 3. Bash coordina y Python lee metadatos de TAR sin extraer ni
ejecutar archivos. Política conservadora: revisar rutas absolutas, componentes
.., barras inversas/dos puntos, enlaces, tipos especiales y SUID/SGID.
Límite de 10000 entradas y 1 GiB de tamaño declarado. 0 sin coincidencias,
1 hallazgos o límite, 2 fallo de lectura. No busca malware ni valida integridad,
contenido, nombres duplicados o todas las particularidades de un extractor.
No es un sandbox: recorrer un comprimido puede consumir CPU/memoria y estos
límites no cubren todas las bombas de descompresión. No lo uses como autorización
automática para extraer archivos desconocidos en producción. Mantener Python
actualizado y usar aislamiento/límites externos para archivos no confiables.

### 20. Generar SBOM con Trivy

```bash
bash 20-generar-sbom.sh mi-api:prueba
```

Requiere Trivy. SBOM es un inventario de componentes de software; guarda CycloneDX
JSON. Puede descargar una imagen del registro; no la ejecuta. Para reproducibilidad
preferí una referencia por digest. No se pide escaneo de vulnerabilidades ni se
bloquea por CVE: un inventario exitoso no significa que la imagen sea segura.
La cobertura depende de los paquetes detectables. Comparte solo reportes revisados:
pueden revelar nombres y versiones internos. Conserva código de salida de Trivy.
Referencia: https://trivy.dev/docs/latest/supply-chain/sbom/

### Validación de esta tanda

bash -n para seis scripts y pruebas locales de espera, comparación de carpetas,
Git temporal y TAR con rutas/enlaces sospechosos. Inodos y Trivy se probaron con
dobles de herramientas para cubrir umbrales, reportes y errores sin escaneos reales.
No se instalaron herramientas ni se extrajeron los TAR inspeccionados.

## Tanda 21 a 23

### 21. Revisar workflows de Actions con Checkov

```bash
bash 21-checkov-actions.sh /ruta/repositorio/.github/workflows
```

Requiere Checkov con framework github_actions. Guarda JSON y stderr; propaga su
código. No ejecuta workflows ni verifica repositorio remoto, secretos o branch
protection. Revisar hallazgos y cantidad de recursos analizados: un reporte sin
fallos puede significar que no reconoció archivos. Configuración/exclusiones del
proyecto afectan cobertura. Referencia: https://www.checkov.io/

### 22. Señalar enlaces simbólicos en artefactos

```bash
bash 22-revisar-enlaces-artefactos.sh /ruta/artefactos
```

Política conservadora para paquetes que no deberían incluir symlinks. Reporta
todos, incluso enlaces válidos/legítimos; no sigue sus destinos ni los borra.
No cruza sistemas de archivos. No detecta hardlinks, modificaciones concurrentes,
malware ni rutas peligrosas dentro de archivos comprimidos. 1 si hay enlaces;
errores de find se propagan, no se presentan como ausencia de hallazgos.

### 23. Verificar exclusiones Git efectivas

```bash
bash 23-comprobar-exclusiones-git.sh /ruta/raiz/repositorio
```

Comprueba rutas de prueba .env, .env.local y .venv/archivo-de-prueba mediante las
reglas efectivas (también exclusiones globales y .git/info/exclude); no demuestra
que .gitignore portable proteja lo mismo en CI. Consulta si esas rutas exactas
ya están en el índice. No recorre todos los archivos ni busca contenido secreto,
credenciales antiguas o todos los archivos versionados de .venv. Complementar con
Gitleaks y el ejemplo 10 de nombres sensibles. No modifica índice ni reglas.
Usar la raíz del repositorio. 1 ante incidencias; revisar stderr por otros errores.

## Tanda 24 a 26

### 24. Revisar configuración de un contenedor existente

```bash
bash 24-revisar-contenedor.sh nombre-contenedor
```

Docker y Python 3. Solo inspect, sin iniciar/detener/modificar el contenedor.
Política de práctica: revisar privileged, raíz escribible, usuario root/no
explícito, red host y montaje en rutas habituales del socket Docker. Coincidencia
no demuestra vulnerabilidad: algunas cargas necesitan excepciones justificadas.
No inspecciona todos los namespaces, capabilities, seccomp, ACL ni sockets en
rutas alternativas. Un nombre de usuario no resuelto no garantiza UID no root.
inspect.json puede incluir secretos en variables: privado, no compartir sin revisar.
1 coincidencias; 2 JSON inválido; fallos de Docker propagan su código.
Referencia: https://docs.docker.com/reference/cli/docker/inspect/

### 25. Verificar firma separada

```bash
bash 25-verificar-firma-archivo.sh publica.pem firma.bin artefacto.zip
```

OpenSSL, firma SHA256 compatible con openssl dgst y clave pública RSA/ECDSA PEM.
No acepta firma GPG ni archivo de certificado como sustituto automático de clave.
No firma, ejecuta ni modifica el artefacto. La clave pública debe obtenerse y
validarse por un canal confiable. Una firma válida demuestra correspondencia con
esa clave, no que el artefacto sea benigno ni que el firmante esté autorizado.
Errores de formato y firmas inválidas producen fallo: consultar reportes.
La carpeta circuito-03 contiene una demo con claves efímeras, no credenciales reales.
Referencia: https://docs.openssl.org/3.0/man1/openssl-dgst/

### 26. Limitar tamaño de blobs en el índice de Git

```bash
bash 26-limitar-tamano-staged.sh /ruta/repositorio 5242880
```

Git: revisa TODOS los blobs del índice, incluso archivos sin cambios, contra el
límite de bytes. No revisa tamaño de archivos del working tree ni contenido de
submódulos. Aplica al tamaño del puntero en Git LFS, no al artefacto almacenado
externamente. Puede contar varias etapas de un conflicto. No detecta secretos ni
vulnerabilidades: control preventivo de repositorio para complementar CI.
0 dentro del límite; 1 entradas demasiado grandes; otros fallos según herramienta.

## Tanda 27 a 29

### 27. Marcadores de clave privada en Git

```bash
bash 27-buscar-claves-en-indice.sh /ruta/repositorio
```

Git grep sobre TODO el índice: busca encabezados PEM/OpenSSH habituales y reporta
solo rutas escapadas, no valores. No examina archivos binarios, secretos sin ese
encabezado, historial ni archivos sin preparar. Una fixture puede coincidir sin
ser una clave real. Complementa Gitleaks, no lo reemplaza. 1 ante coincidencias;
0 sin ellas; error Git conservado. No revoca, borra ni modifica claves.

### 28. Primer redirect desde HTTPS

```bash
bash 28-revisar-redireccion-https.sh https://tu-web.example/
```

curl hace GET sin seguir redirecciones y verifica TLS normalmente. Comprueba si
el primer 301/302/303/307/308 conduce a HTTPS. No hace falta que sea mismo host;
NO comprueba open redirects, confianza del destino ni saltos posteriores. Un 200
no es un fallo de seguridad pero devuelve 2 (no se pudo aplicar esta prueba).
1 destino no HTTPS, 0 primer salto HTTPS. Curl conserva errores de conexión.
El reporte de redirect puede contener parámetros sensibles: mantenerlo privado.
Usar solo URLs propias/autorizadas, sin credenciales en ellas. Requiere Python 3.

### 29. Política de Pod JSON local

```bash
bash 29-revisar-pod-json.sh ./pod.json
```

Sin kubectl, clúster ni despliegue. Python lee kind Pod, no YAML/Deployment/List.
Revisa contenedores normales, init y efímeros: runAsNonRoot heredado del Pod si
corresponde, allowPrivilegeEscalation false explícito, privileged no true y
readOnlyRootFilesystem true. No valida todos los tipos/schema Kubernetes ni
conflictos de UID, Windows, capabilities, mounts, seccomp o comportamiento real.
No sustituye admisión Pod Security ni Checkov. 1 coincidencias, 2 entrada inválida.
Referencia: https://kubernetes.io/docs/tasks/configure-pod-container/security-context/

## Tanda 30 a 32: controles para observabilidad y componentes

### 30. Validar exposición Prometheus guardada

```bash
curl --fail -o /tmp/metricas.prom http://localhost:8005/metrics
bash 30-validar-metricas-prometheus.sh /tmp/metricas.prom
```

Requiere promtool. check metrics lee stdin, sin peticiones de red. Lint/formato no
revela todos los datos sensibles ni valida semántica, permisos o cardinalidad real.
Reportes privados pueden contener fragmentos de métricas; no se imprimen crudos.
Conserva código de promtool. Complementa controles de seguridad, no escáner SAST.

### 31. Validar archivo de reglas Prometheus

```bash
bash 31-validar-reglas-prometheus.sh ../circuito-05/observabilidad/alertas.yml
```

Requiere promtool. Valida sintaxis/reglas, no demuestra que la alerta funcione ni
que haya métricas disponibles. Para comportamientos temporales agregar promtool
test rules con fixtures de series. No recarga Prometheus ni crea notificaciones.
Referencia: https://prometheus.io/docs/prometheus/latest/command-line/promtool/

### 32. Inventariar licencias declaradas en SBOM

```bash
bash 32-revisar-licencias-sbom.sh /tmp/sbom.cyclonedx.json
```

Python 3. CycloneDX JSON con componentes; recorre componentes anidados y reporta
licencias declaradas y cantidad sin declarar. 1 faltan licencias; 2 formato no
compatible o sin componentes; 0 todas tienen alguna declaración. No valida SPDX,
compatibilidad, obligaciones ni veracidad de la declaración: no es aprobación
legal ni análisis de vulnerabilidades. No cubre services ni todas las propiedades
posibles del estándar. Reporte contiene nombres/versiones internos: mantener privado.
