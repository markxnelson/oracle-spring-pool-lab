# Oracle Spring Pool Lab Validation

Status: live smoke validation passed; host-side k6 installation remains environment-dependent.

## Verified

- `mvn -DskipTests package` completed successfully.
- Maven compiled 7 Java source files and repackaged the Spring Boot jar.
- Dependency resolution confirmed:
  - Spring Boot starter JDBC `4.0.6`
  - HikariCP `7.0.2`
  - Oracle Spring Boot Starter for UCP `26.2.0`
  - Transitive Oracle JDBC/UCP/ONS artifacts `23.9.0.25.07`
- `bash -n` passed for every script in `scripts/` and `setup/`.
- `docker compose config` parsed the Compose file.
- `scripts/start-db.sh` started Oracle Database Free from `container-registry.oracle.com/database/free:latest`, observed container health, and created the local demo user.
- The local demo database user connected successfully to `FREEPDB1`.
- Hikari profile live smoke passed:
  - `/health` returned `status=up`, `profile=hikari`, and `database=up`.
  - `/query` returned `status=ok`.
  - `/query-with-delay?ms=250` returned `status=ok`.
- UCP profile live smoke passed:
  - `/health` returned `status=up`, `profile=ucp`, and `database=up`.
  - `/query` returned `status=ok`.
  - `/query-with-delay?ms=250` returned `status=ok`.
- UCP host-side saturation smoke passed with 20 concurrent delayed requests:
  - observed both `200` and controlled `503` responses;
  - sample `503` body returned `status=connection_acquisition_failed`.

## Fixed During Live Validation

- Replaced the generated default image tag `gvenzl/oracle-free:26-slim-faststart`, which was not pullable in this environment, with Oracle Container Registry's `container-registry.oracle.com/database/free:latest`.
- Replaced the generated `healthcheck.sh` healthcheck, which is not present in the OCR image, with a SQL*Plus readiness check.
- Changed the container password environment variable from `ORACLE_PASSWORD` to `ORACLE_PWD`.
- Added `setup/01-create-app-user.sh` and made `scripts/start-db.sh` run it after database readiness.
- Loosened the launcher scripts from exactly JDK 21 to JDK 21 or newer; validation ran on Java `25.0.2`.

## Not Fully Verified

- `scripts/load.sh` now requires k6 installed on the Docker host and defaults to `http://localhost:8080`.
- The host k6 binary was not available in this sandbox, so the script path is syntax-validated and dependency-check validated, but its successful HTTP checks remain to be verified on a normal local Docker host with k6 installed.

## Notes

The final workspace intentionally keeps the article-described Spring Boot, Docker Compose, and k6 demo rather than the earlier smaller smoke-test demo.
