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

export ORACLE_DB_HOST="${ORACLE_DB_HOST:-localhost}"
export ORACLE_DB_PORT="${ORACLE_DB_PORT:-1521}"
export ORACLE_DB_SERVICE="${ORACLE_DB_SERVICE:-FREEPDB1}"
export ORACLE_DB_USERNAME="${ORACLE_DB_USERNAME:-pool_app}"
export ORACLE_DB_PASSWORD="${ORACLE_DB_PASSWORD:-change_this_local_demo_password}"

echo "Starting Oracle Database container for the pool lab..."
echo "First startup can take several minutes while the database initializes."

docker compose up -d oracle-db

echo "Waiting for database container health..."

for attempt in $(seq 1 90); do
  status="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' "${CONTAINER_NAME}" 2>/dev/null || true)"

  if [ "${status}" = "healthy" ]; then
    echo "Ensuring local demo database user exists..."
    docker exec \
      -e APP_USER="${ORACLE_DB_USERNAME}" \
      -e APP_USER_PASSWORD="${ORACLE_DB_PASSWORD}" \
      "${CONTAINER_NAME}" \
      bash /opt/oracle/scripts/setup/01-create-app-user.sh >/dev/null

    echo "Oracle Database is ready."
    echo
    echo "Local connection values:"
    echo "  host: ${ORACLE_DB_HOST}"
    echo "  port: ${ORACLE_DB_PORT}"
    echo "  service: ${ORACLE_DB_SERVICE}"
    echo "  username: ${ORACLE_DB_USERNAME}"
    exit 0
  fi

  if [ "${status}" = "unhealthy" ]; then
    echo "Database container is unhealthy."
    echo "Inspect logs with:"
    echo "  docker logs ${CONTAINER_NAME}"
    exit 1
  fi

  printf "  attempt %s/90: health=%s\n" "${attempt}" "${status}"
  sleep 10
done

echo "Timed out waiting for Oracle Database readiness."
echo "Inspect logs with:"
echo "  docker logs ${CONTAINER_NAME}"
exit 1
