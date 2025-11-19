#!/bin/bash

# Configuración
IMAGE_NAME="flask-app"
NETWORK_NAME="app-network"
WEB_UI_PORT=80
MQTT_PORT=1883
MQTT_TOPIC="fnaf/theories"

# 1. Creación de la red Docker
docker network create $NETWORK_NAME 2>/dev/null || echo "Red ya existe o creada"

# 2. Crear directorio de configuración de Mosquitto si no existe
mkdir -p mosquitto/config

# 3. Crear archivo de configuración de Mosquitto si no existe
if [ ! -f mosquitto/config/mosquitto.conf ]; then
    cat > mosquitto/config/mosquitto.conf << EOF
listener 1883
allow_anonymous true
EOF
    echo "Archivo de configuración de Mosquitto creado"
fi

# 4. Iniciar Mosquitto Broker
docker run -d \
    --name mosquitto-broker \
    --network $NETWORK_NAME \
    -p $MQTT_PORT:1883 \
    -v $(pwd)/mosquitto/config:/mosquitto/config \
    eclipse-mosquitto

if [ $? -ne 0 ]; then
    echo "Error: Falló la creación del broker MQTT"
    exit 1
fi

# Esperar un momento para que el broker se inicie completamente
sleep 2

# 5. Build de la imagen de la aplicación
docker build -t $IMAGE_NAME .

if [ $? -ne 0 ]; then
    echo "Error: Falló la construcción de la imagen"
    exit 1
fi

# 6. Iniciando containers de la aplicación en modo detached
# Container DB (capa de base de datos - no tiene NEXT)
docker run -d \
    --name db \
    --network $NETWORK_NAME \
    -e SERVICE_NAME=db \
    -e MQTT_BROKER=mosquitto-broker \
    -e MQTT_PORT=1883 \
    -e MQTT_TOPIC=$MQTT_TOPIC \
    -e MQTT_MESSAGE="db" \
    $IMAGE_NAME

# Container APP (capa de aplicación - NEXT apunta a db)
docker run -d \
    --name app \
    --network $NETWORK_NAME \
    -e SERVICE_NAME=app \
    -e NEXT=db \
    -e MQTT_BROKER=mosquitto-broker \
    -e MQTT_PORT=1883 \
    -e MQTT_TOPIC=$MQTT_TOPIC \
    -e MQTT_MESSAGE="app" \
    $IMAGE_NAME

# Container WEB-UI (capa de presentación - NEXT apunta a app)
docker run -d \
    --name web-ui \
    --network $NETWORK_NAME \
    -e SERVICE_NAME=web-ui \
    -e NEXT=app \
    -e MQTT_BROKER=mosquitto-broker \
    -e MQTT_PORT=1883 \
    -e MQTT_TOPIC=$MQTT_TOPIC \
    -e MQTT_MESSAGE="web-ui" \
    -p $WEB_UI_PORT:80 \
    $IMAGE_NAME

docker ps --filter "network=$NETWORK_NAME" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo "Para suscribirte a los mensajes MQTT ejecuta:"
echo "docker run -it --rm --network $NETWORK_NAME eclipse-mosquitto mosquitto_sub -h mosquitto-broker -p 1883 -t \"$MQTT_TOPIC\""
