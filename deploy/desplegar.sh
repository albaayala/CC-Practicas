#!/bin/sh
# Se ejecuta DENTRO de la máquina virtual, como root, mediante "az vm run-command".
set -eu

SHA="$1"
REPO="albaayala/CC-Practicas"
DIR=/datos/app
TAG="sha-$(echo "$SHA" | cut -c1-7)"

cloud-init status --wait >/dev/null 2>&1 || true
mkdir -p "$DIR" && cd "$DIR"

curl -fsSL "https://raw.githubusercontent.com/${REPO}/${SHA}/compose.prod.yaml" -o compose.yaml

# Los secretos se generan en la máquina la primera vez y no salen de ella
if [ ! -f .env ]; then
  umask 077
  {
    echo "JWT_SECRET=$(openssl rand -hex 16)"
    echo "LOGIN_DB_PASSWORD=$(openssl rand -hex 16)"
    echo "TAREAS_DB_PASSWORD=$(openssl rand -hex 16)"
    echo "ESTADISTICAS_DB_PASSWORD=$(openssl rand -hex 16)"
  } > .env
fi
sed -i '/^IMAGE_TAG=/d' .env
echo "IMAGE_TAG=${TAG}" >> .env

docker compose pull
docker compose up -d --remove-orphans

# Comprobación de salud: si algún servicio no responde, el despliegue falla
for puerto in 8000 8001 8002; do
  ok=0
  for i in $(seq 1 30); do
    if curl -fsS "http://localhost:${puerto}/health" >/dev/null; then ok=1; break; fi
    sleep 2
  done
  [ "$ok" -eq 1 ] || { echo "El servicio del puerto ${puerto} no responde"; exit 1; }
done
echo "Despliegue correcto: ${TAG}"