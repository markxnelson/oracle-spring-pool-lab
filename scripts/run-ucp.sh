#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${ROOT_DIR}/.env"

cd "${ROOT_DIR}"

if ! command -v java >/dev/null 2>&1; then
  echo "JDK 21 or newer is required, but 'java' was not found on PATH."
  exit 1
fi

if ! command -v mvn >/dev/null 2>&1; then
  echo "Maven is required, but 'mvn' was not found on PATH."
  exit 1
fi

java_version="$(java -version 2>&1 | awk -F '"' '/version/ {print $2; exit}')"
java_major="${java_version%%.*}"
if [[ "${java_major}" = "1" ]]; then
  java_major="$(printf '%s' "${java_version}" | cut -d. -f2)"
fi

if ! [[ "${java_major}" =~ ^[0-9]+$ ]] || (( java_major < 21 )); then
  echo "JDK 21 or newer is required."
  echo "Found Java version: ${java_version}"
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

export SPRING_DATASOURCE_URL="${SPRING_DATASOURCE_URL:-jdbc:oracle:thin:@//${ORACLE_DB_HOST}:${ORACLE_DB_PORT}/${ORACLE_DB_SERVICE}}"
export SPRING_DATASOURCE_USERNAME="${SPRING_DATASOURCE_USERNAME:-${ORACLE_DB_USERNAME}}"
export SPRING_DATASOURCE_PASSWORD="${SPRING_DATASOURCE_PASSWORD:-${ORACLE_DB_PASSWORD}}"
export APP_PORT="${APP_PORT:-8080}"

echo "Starting Oracle Spring Pool Lab with UCP profile..."
echo "If port ${APP_PORT} is already in use, stop the Hikari app with Ctrl+C first."
echo "Application port: ${APP_PORT}"
echo
echo "After startup, try:"
echo "  curl -s http://localhost:${APP_PORT}/health"
echo "  curl -s http://localhost:${APP_PORT}/query"
echo "  curl -s \"http://localhost:${APP_PORT}/query-with-delay?ms=1000\""
echo

exec mvn spring-boot:run -Dspring-boot.run.profiles=ucp
