#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Uso: $0 <device-id> <senha-do-p12>" >&2
  exit 1
fi

DEVICE_ID="$1"
P12_PASSWORD="$2"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVICE_DIR="${ROOT_DIR}/pki/generated/devices/${DEVICE_ID}"
ALLOWED_DIR="${ROOT_DIR}/pki/clients/allowed"
KEY_FILE="${DEVICE_DIR}/client.key"
CRT_FILE="${DEVICE_DIR}/client.crt"
P12_FILE="${DEVICE_DIR}/client.p12"

mkdir -p "${DEVICE_DIR}" "${ALLOWED_DIR}"

openssl req \
  -x509 \
  -newkey rsa:4096 \
  -sha256 \
  -days 825 \
  -nodes \
  -subj "/CN=${DEVICE_ID}/O=Media Device" \
  -keyout "${KEY_FILE}" \
  -out "${CRT_FILE}" \
  -extensions v3_req \
  -config <(
    cat <<EOF
[req]
distinguished_name=req_distinguished_name
x509_extensions=v3_req
prompt=no

[req_distinguished_name]
CN=${DEVICE_ID}
O=Media Device

[v3_req]
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=clientAuth
subjectAltName=DNS:${DEVICE_ID}
EOF
  )

openssl pkcs12 \
  -export \
  -inkey "${KEY_FILE}" \
  -in "${CRT_FILE}" \
  -out "${P12_FILE}" \
  -name "${DEVICE_ID}" \
  -passout "pass:${P12_PASSWORD}"

cp "${CRT_FILE}" "${ALLOWED_DIR}/${DEVICE_ID}.crt"
"${ROOT_DIR}/scripts/rebuild-trust-bundle.sh"

cat <<EOF
Certificado emitido para ${DEVICE_ID}.
- Certificado PEM: ${CRT_FILE}
- Chave privada: ${KEY_FILE}
- Bundle PKCS#12: ${P12_FILE}
- Certificado autorizado no servidor: ${ALLOWED_DIR}/${DEVICE_ID}.crt

Se o Caddy ja estiver em execucao, rode:
make reload-caddy
EOF
