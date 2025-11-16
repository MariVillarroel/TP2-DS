# Imagen base de Python (puede ser 3.11, 3.12, etc.)
FROM python:3.11-slim

# Evita problemas de buffering de logs
ENV PYTHONUNBUFFERED=1

# Definimos el directorio de trabajo dentro del contenedor
WORKDIR /app

# Copiamos primero requirements para aprovechar la cache de Docker
COPY requirements.txt /app/

# Instalamos dependencias
RUN pip install --no-cache-dir -r requirements.txt

# Copiamos el resto del código (app.py, etc.)
COPY app.py /app/

# Puerto interno donde correrá Flask dentro del contenedor
ENV PORT=80

# Exponemos el puerto interno 80 (informativo)
EXPOSE 80

# Comando por defecto: ejecutar la app
CMD ["python", "app.py"]
