# AWS: resumir CloudWatch Logs

```bash
cd /home/facundo/personal/automatizaciones-bash/aws
AWS_PROFILE=mi-perfil bash 01-resumir-cloudwatch.sh /aws/lambda/mi-funcion us-east-1 30 1000
```

Usá un perfil ya autenticado y un grupo existente en esa región. Si no usás
perfiles con nombre, omití AWS_PROFILE. Requiere AWS CLI v2, Python 3, GNU date
y permiso logs:FilterLogEvents sobre el grupo. No crea políticas ni inicia sesión.
No contiene credenciales ni se ha conectado a una cuenta al crear el ejemplo.

Qué hace:
1. Fija inicio y fin del intervalo usando el reloj local (en milisegundos Unix).
2. Consulta FilterLogEvents con paginación automática hasta el máximo de eventos.
3. Guarda eventos originales, mensajes JSONL y resumen por palabras clave.
4. Conserva el error de AWS en un archivo si falla y no produce un falso resumen vacío.
5. Señala resultado parcial si AWS CLI devuelve un token para continuar.

0: consulta y resumen sin token pendiente; 3: resultado parcial; 2: fallo al
interpretar la respuesta; errores AWS conservan su código; 64: entrada inválida.
Que no haya token significa agotada la paginación de esa consulta, no garantiza
que no lleguen después eventos retrasados del mismo intervalo.

Por defecto consulta 30 minutos y hasta 1000 eventos. Máximos: 24 horas y 10000.
El máximo limita eventos devueltos, NO el trabajo total de búsqueda ni su tiempo:
puede requerir muchas llamadas. Los timeouts CLI se aplican a llamadas, no a todo
el proceso. No se ejecuta CloudWatch Logs Insights ni se configura monitoreo.

FilterLogEvents ordena de más antiguo a más nuevo: si se trunca, NO son "los últimos
1000". Para continuar se necesita reutilizar el mismo inicio/fin y el NextToken
mediante --starting-token; el script no implementa esa continuación. Reducí el
intervalo o ajustá el límite, teniendo presente que repetirlo no es continuar.

El conteo es por EVENTO que contiene palabras, no por línea ni por nivel real:
"no error" coincide y un evento puede contribuir a varias categorías. El análisis
es local. No agrega alarmas, manda mensajes ni modifica recursos AWS.

Los logs pueden contener datos sensibles aunque el comando sea de lectura.
Carpetas/archivos se crean privados con umask 077. No se imprimen mensajes crudos.
Los reportes se guardan por defecto en ./reportes-cloudwatch; se recomienda fijar
REPORT_DIR fuera del repositorio. No compartir eventos.json sin revisar.

Ejemplo de convertir un resultado local al resumen compacto:

```bash
python3 -m json.tool reportes-cloudwatch/consulta-XXXXXX/resumen.json
```

Pruebas realizadas: AWS CLI simulada con respuesta completa, vacía, parcial y
fallo de permisos; sin llamadas a AWS ni instalación de herramientas.
Referencia: https://docs.aws.amazon.com/cli/latest/reference/logs/filter-log-events.html
