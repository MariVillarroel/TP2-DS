#!/bin/bash

# Configuración
IMAGE_NAME="flask-app"
NETWORK_NAME="app-network"
WEB_UI_PORT=80

# 1. Build de la imagen
docker build -t $IMAGE_NAME .

if [ $? -ne 0 ]; then
    echo "Error: Falló la construcción de la imagen"
    exit 1
fi

# 2. Creación de la red Docker
docker network create $NETWORK_NAME 2>/dev/null || echo "✓ Red ya existe o creada"

# 3. Iniciando containers en modo detached
# Container DB (capa de base de datos - no tiene NEXT)
docker run -d \
    --name db \
    --network $NETWORK_NAME \
    -e SERVICE_NAME=db \
    $IMAGE_NAME

# Container APP (capa de aplicación - NEXT apunta a db)
docker run -d \
    --name app \
    --network $NETWORK_NAME \
    -e SERVICE_NAME=app \
    -e NEXT=db \
    $IMAGE_NAME

# Container WEB-UI (capa de presentación - NEXT apunta a app)
docker run -d \
    --name web-ui \
    --network $NETWORK_NAME \
    -e SERVICE_NAME=web-ui \
    -e NEXT=app \
    -p $WEB_UI_PORT:80 \
    $IMAGE_NAME

docker run -d \
    --name broker \
    --network $NETWORK_NAME \
    -e SERVICE_NAME=broker \
    -p 1883:1883 \
    eclipse-mosquitto

docker ps --filter "network=$NETWORK_NAME" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

