#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CORE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
WORKSPACE_DIR="$(cd "${CORE_DIR}/.." && pwd)"
BACKEND_DIR="${WORKSPACE_DIR}/itasset-dxos-backend"
FRONTEND_DIR="${WORKSPACE_DIR}/itasset-dxos-frontend"

WITH_FINOPS=false
ACTION="up"

for arg in "$@"; do
  case "$arg" in
    --with-finops)
      WITH_FINOPS=true
      ;;
    down|--down)
      ACTION="down"
      ;;
    up|--up)
      ACTION="up"
      ;;
    -h|--help)
      echo "Usage: $0 [up|down] [--with-finops]"
      exit 0
      ;;
    *)
      echo "[ERROR] Unknown argument: $arg" >&2
      echo "Usage: $0 [up|down] [--with-finops]" >&2
      exit 1
      ;;
  esac
done

has_compose_file() {
  local dir="$1"
  for f in docker-compose.yml docker-compose.yaml compose.yml compose.yaml; do
    if [[ -f "${dir}/${f}" ]]; then
      return 0
    fi
  done
  return 1
}

ensure_env_file() {
  local dir="$1"
  if [[ ! -f "${dir}/.env" && -f "${dir}/.env.example" ]]; then
    cp "${dir}/.env.example" "${dir}/.env"
    echo "[INFO] Created .env from .env.example in ${dir}"
  fi
}

if [[ "${ACTION}" == "down" ]]; then
  echo "[STEP] Stopping ITAsset DX-OS stack..."

  if has_compose_file "${FRONTEND_DIR}"; then
    echo "[INFO] Stopping itasset-dxos-frontend..."
    (cd "${FRONTEND_DIR}" && docker compose down)
  fi

  if has_compose_file "${BACKEND_DIR}"; then
    echo "[INFO] Stopping itasset-dxos-backend (including plugin-finops)..."
    (cd "${BACKEND_DIR}" && docker compose --profile plugin-finops down)
  fi

  if has_compose_file "${CORE_DIR}"; then
    echo "[INFO] Stopping itasset-dxos-core..."
    (cd "${CORE_DIR}" && docker compose down)
  fi

  echo "[OK] All available services stopped."
  exit 0
fi

echo "[STEP] Starting ITAsset DX-OS stack on network dxos-net..."

# 1. Core (Layer 1)
ensure_env_file "${CORE_DIR}"
echo "[INFO] Starting itasset-dxos-core..."
(cd "${CORE_DIR}" && docker compose up -d)

# 2. Backend (Layer 3)
if has_compose_file "${BACKEND_DIR}"; then
  ensure_env_file "${BACKEND_DIR}"
  if [[ "${WITH_FINOPS}" == "true" ]]; then
    echo "[INFO] Starting itasset-dxos-backend with profile 'plugin-finops'..."
    (cd "${BACKEND_DIR}" && docker compose --profile plugin-finops up -d)
  else
    echo "[INFO] Starting itasset-dxos-backend..."
    (cd "${BACKEND_DIR}" && docker compose up -d)
  fi
else
  echo "[INFO] Skipping itasset-dxos-backend (no compose file found yet)."
fi

# 3. Frontend (Layer 2)
if has_compose_file "${FRONTEND_DIR}"; then
  ensure_env_file "${FRONTEND_DIR}"
  echo "[INFO] Starting itasset-dxos-frontend..."
  (cd "${FRONTEND_DIR}" && docker compose up -d)
else
  echo "[INFO] Skipping itasset-dxos-frontend (no compose file found yet)."
fi

echo "[OK] ITAsset DX-OS startup orchestration completed."
