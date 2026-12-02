# Copia para análisis estático de Checkov; construir con el de 06-trivy.
FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1
WORKDIR /practica
COPY app ./app
COPY pruebas ./pruebas
USER 10001:10001
CMD ["python", "-m", "unittest", "discover", "-s", "pruebas", "-v"]
