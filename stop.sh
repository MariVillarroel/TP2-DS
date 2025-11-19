#!/bin/bash

# Configuración
NETWORK_NAME="app-network"
IMAGE_NAME="flask-app"

# 1. Detener y eliminar containers de la aplicación
CONTAINERS=("web-ui" "app" "db")

echo "Deteniendo containers de la aplicación..."
for container in "${CONTAINERS[@]}"; do
    if [ "$(docker ps -aq -f name=^${container}$)" ]; then
        docker stop $container >/dev/null 2>&1
        docker rm $container >/dev/null 2>&1
        echo "✓ Container '$container' eliminado"
    else
        echo "○ Container '$container' no existe"
    fi
done

# 2. Detener y eliminar Mosquitto Broker
echo "Deteniendo Mosquitto Broker..."
if [ "$(docker ps -aq -f name=^mosquitto-broker$)" ]; then
    docker stop mosquitto-broker >/dev/null 2>&1
    docker rm mosquitto-broker >/dev/null 2>&1
    echo "✓ Mosquitto Broker eliminado"
else
    echo "○ Mosquitto Broker no existe"
fi

# 3. Eliminar red Docker
if [ "$(docker network ls -q -f name=^${NETWORK_NAME}$)" ]; then
    docker network rm $NETWORK_NAME >/dev/null 2>&1
    echo "✓ Red '$NETWORK_NAME' eliminada"
else
    echo "○ Red '$NETWORK_NAME' no existe"
fi

