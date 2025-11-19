import os
import socket

from flask import Flask
import requests
from dotenv import load_dotenv
import paho.mqtt.publish as publish

# Cargamos variables desde .env (solo en desarrollo local)
load_dotenv()

app = Flask(__name__)


def get_service_name() -> str:
    """
    Lee el nombre lógico del servicio desde la variable de entorno SERVICE_NAME.
    """
    service = os.getenv("SERVICE_NAME")
    if not service:
        service = "unknown-service"
    return service


def get_local_ip() -> str:
    """
    Obtiene la IP local del contenedor / máquina.
    Método clásico con socket, similar a los ejemplos simples de Flask.
    """
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        # No necesitamos que exista realmente esa IP, solo nos ayuda
        # a que el sistema nos diga cuál es la IP de salida.
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
    except Exception:
        ip = "0.0.0.0"
    finally:
        s.close()
    return ip


def publish_mqtt_message(topic: str, message: str):
    """
    Publica un mensaje en el broker MQTT.
    """
    mqtt_broker = os.getenv("MQTT_BROKER", "mosquitto-broker")
    mqtt_port = int(os.getenv("MQTT_PORT", 1883))
    
    try:
        publish.single(
            topic,
            payload=message,
            hostname=mqtt_broker,
            port=mqtt_port
        )
        print(f"[MQTT] Publicado en '{topic}': {message}")
    except Exception as e:
        print(f"[ERROR publicando en MQTT: {e}]")


def call_next_service(next_service: str) -> str:
    """
    Llama al siguiente servicio en la cadena, usando su nombre como host Docker.
    Por ejemplo, si next_service = 'app', hace GET a 'http://app/ds-app'.
    """
    if not next_service:
        return ""

    url = f"http://{next_service}/ds-app"
    
    # Publicar mensaje MQTT antes de hacer el request
    mqtt_topic = os.getenv("MQTT_TOPIC", "fnaf/theories")
    service_name = get_service_name()
    mqtt_message = os.getenv("MQTT_MESSAGE", f"{service_name} -> Llamando a {next_service}")
    
    publish_mqtt_message(mqtt_topic, mqtt_message)

    try:
        response = requests.get(url, timeout=3)
        response.raise_for_status()
        return response.text
    except requests.exceptions.RequestException as e:
        # En desarrollo conviene ver el error. Luego se puede hacer más simple.
        return f"[ERROR llamando a {url}: {e}]\n"


@app.route("/ds-app")
def ds_app():
    """
    Ruta principal del TP.
    Arma su propia línea 'SERVICE_NAME (IP)' y, si hay NEXT,
    concatena lo que responda el siguiente servicio.
    """
    service_name = get_service_name()
    ip = get_local_ip()
    my_line = f"{service_name} ({ip})\n"

    next_service = os.getenv("NEXT")
    if not next_service:
        # Este es el caso del 'db', que no llama a nadie más
        # Pero también publica su nombre al MQTT
        mqtt_topic = os.getenv("MQTT_TOPIC", "fnaf/theories")
        mqtt_message = os.getenv("MQTT_MESSAGE", f"{service_name} -> Fin de la cadena")
        publish_mqtt_message(mqtt_topic, mqtt_message)
        return my_line

    # Caso web-ui o app: llaman al siguiente servicio.
    next_response = call_next_service(next_service)
    return my_line + next_response


if __name__ == "__main__":
    # Para desarrollo local dejamos el puerto 5000,
    # en Docker usaremos el 80 interno.
    port = int(os.getenv("PORT", 5000))
    app.run(host="0.0.0.0", port=port)