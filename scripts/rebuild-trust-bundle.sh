#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ALLOWED_DIR="${ROOT_DIR}/pki/clients/allowed"
BUNDLE_FILE="${ROOT_DIR}/pki/trusted-clients.pem"

mkdir -p "${ALLOWED_DIR}"

shopt -s nullglob
certs=("${ALLOWED_DIR}"/*.crt)
shopt -u nullglob

if [ "${#certs[@]}" -eq 0 ]; then
  : > "${BUNDLE_FILE}"
  echo "Nenhum certificado permitido encontrado em ${ALLOWED_DIR}."
  echo "Arquivo de confiança criado vazio em ${BUNDLE_FILE}."
  exit 0
fi

cat "${certs[@]}" > "${BUNDLE_FILE}"
echo "Bundle reconstruido em ${BUNDLE_FILE} com ${#certs[@]} certificado(s)."
