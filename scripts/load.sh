#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${ROOT_DIR}/.env"

cd "${ROOT_DIR}"

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is required for the database container, but was not found on PATH."
  exit 1
fi

if ! command -v k6 >/dev/null 2>&1; then
  echo "k6 is required on the Docker host for this load script."
  echo "Install k6 locally, then rerun this command from the same host running the Spring Boot app."
  exit 1
fi

if [ -f "${ENV_FILE}" ]; then
  set -a
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
  set +a
fi

export TARGET_URL="${TARGET_URL:-http://localhost:8080}"
export ENDPOINT="${ENDPOINT:-/query-with-delay}"
export DELAY_MS="${DELAY_MS:-1500}"
export VUS="${VUS:-12}"
export DURATION="${DURATION:-30s}"

echo "Running k6 on the Docker host against ${TARGET_URL}${ENDPOINT}?ms=${DELAY_MS}"
echo "VUS=${VUS} DURATION=${DURATION}"
echo
echo "This is a local concurrency run, not a production benchmark."
echo

k6 run "${ROOT_DIR}/load/pool-saturation.js"
