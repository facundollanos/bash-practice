FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /practica
COPY requirements.txt .
RUN python -m pip install --no-cache-dir -r requirements.txt
COPY app ./app
COPY pruebas ./pruebas
USER 10001:10001
EXPOSE 8000
CMD ["python", "-m", "app.servidor"]
