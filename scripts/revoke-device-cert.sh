#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Uso: $0 <device-id>" >&2
  exit 1
fi

DEVICE_ID="$1"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ALLOWED_CERT="${ROOT_DIR}/pki/clients/allowed/${DEVICE_ID}.crt"

if [ ! -f "${ALLOWED_CERT}" ]; then
  echo "Certificado nao encontrado: ${ALLOWED_CERT}" >&2
  exit 1
fi

rm -f "${ALLOWED_CERT}"
"${ROOT_DIR}/scripts/rebuild-trust-bundle.sh"

cat <<EOF
Certificado do dispositivo ${DEVICE_ID} removido da lista de confianca.

Se o Caddy ja estiver em execucao, rode:
make reload-caddy
EOF
