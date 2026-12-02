#!/usr/bin/env sh
# SPDX-License-Identifier: Apache-2.0

set -eu

WORKFLOW_DIR="/home/node/.n8n/workflows"

if [ -d "${WORKFLOW_DIR}" ] && ls "${WORKFLOW_DIR}"/*.json >/dev/null 2>&1; then
  echo "[n8n-init] Importing workflows from ${WORKFLOW_DIR}..."
  n8n import:workflow --separate --input="${WORKFLOW_DIR}"

  echo "[n8n-init] Publishing imported workflows..."
  for wf_id in $(n8n list:workflow --onlyId); do
    echo "[n8n-init] Publishing workflow ID: ${wf_id}"
    n8n publish:workflow --id="${wf_id}"
  done
else
  echo "[n8n-init] No workflow JSON files found in ${WORKFLOW_DIR}."
fi

echo "[n8n-init] Starting n8n server..."
exec n8n start
