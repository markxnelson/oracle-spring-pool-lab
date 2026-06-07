#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${ROOT_DIR}/.env"
CONTAINER_NAME="oracle-spring-pool-lab-db"

cd "${ROOT_DIR}"

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is required but was not found on PATH."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "Docker Compose is required but is not available through 'docker compose'."
  exit 1
fi

if [ -f "${ENV_FILE}" ]; then
  set -a
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
  set +a
fi

echo "Restarting the local Oracle Database container..."
echo "This is local restart observation only, not failover validation."

docker compose restart oracle-db

echo "Waiting for database container health..."

for attempt in $(seq 1 90); do
  status="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' "${CONTAINER_NAME}" 2>/dev/null || true)"

  if [ "${status}" = "healthy" ]; then
    echo "Oracle Database is ready again."
    echo
    echo "This was local restart observation only."
    echo "It did not validate RAC, FAN, FCF, Runtime Connection Load Balancing,"
    echo "Transparent Application Continuity, or Application Continuity."
    exit 0
  fi

  if [ "${status}" = "unhealthy" ]; then
    echo "Database container is unhealthy after restart."
    echo "Inspect logs with:"
    echo "  docker logs ${CONTAINER_NAME}"
    exit 1
  fi

  printf "  attempt %s/90: health=%s\n" "${attempt}" "${status}"
  sleep 10
done

echo "Timed out waiting for Oracle Database readiness after restart."
echo "Inspect logs with:"
echo "  docker logs ${CONTAINER_NAME}"
exit 1
