#!/bin/bash

# Configuración
NETWORK_NAME="app-network"
IMAGE_NAME="flask-app"
BROKER_IMAGE="eclipse-mosquitto"

# 2. Detener y eliminar containers
CONTAINERS=("web-ui" "app" "db")

for container in "${CONTAINERS[@]}"; do
    if [ "$(docker ps -aq -f name=^${container}$)" ]; then
        docker stop $container >/dev/null 2>&1
        docker rm $container >/dev/null 2>&1
        echo "Container '$container' eliminado"
    else
        echo "Container '$container' no existe"
    fi
done

# 3. Eliminar red Docker
if [ "$(docker network ls -q -f name=^${NETWORK_NAME}$)" ]; then
    docker network rm $NETWORK_NAME >/dev/null 2>&1
else
    echo "Red '$NETWORK_NAME' no existe"
fi

# 1. Intento único de eliminar las imágenes por nombre (no buscamos dangling)
for image in "${IMAGE_NAME}" "${BROKER_IMAGE}"; do
    if [ -n "$(docker images -q "${image}" 2>/dev/null)" ]; then
        if docker rmi "${image}" >/dev/null 2>&1; then
            echo "Imagen '${image}' eliminada"
        else
            echo "No se pudo eliminar la imagen '${image}' (intento único)"
        fi
    fi
done
