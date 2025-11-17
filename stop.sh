#!/bin/bash

# Configuración
NETWORK_NAME="app-network"

# 1. Detener y eliminar containers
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

# 2. Eliminar red Docker
if [ "$(docker network ls -q -f name=^${NETWORK_NAME}$)" ]; then
    docker network rm $NETWORK_NAME >/dev/null 2>&1
else
    echo "Red '$NETWORK_NAME' no existe"
fi
