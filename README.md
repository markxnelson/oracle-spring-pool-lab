# Oracle Spring Pool Lab: HikariCP and UCP

This demo runs one Spring Boot 4 application against Oracle Database with two profiles:

- `hikari`: HikariCP through Spring Boot-style configuration.
- `ucp`: Oracle Universal Connection Pool using Oracle UCP classes provided by Oracle Spring Boot Starter for UCP.

The app exposes:

- `GET /health`
- `GET /query`
- `GET /query-with-delay?ms=...`

The delayed endpoint borrows a database connection first, holds it during a Java-side delay, and then runs a simple Oracle query. k6 running on the Docker host can then create enough concurrent delayed requests to make local pool waits and controlled timeout responses visible.

## What this lab demonstrates

- Local Oracle Database connectivity.
- Profile-based switching between HikariCP and UCP.
- Connection acquisition timing around `DataSource.getConnection()`.
- Local pool saturation with intentionally small pools.
- Controlled `503` responses when a pooled connection cannot be acquired in time.

## What this lab does not demonstrate

This is not a high availability lab and not a benchmark.

It does not validate:

- Oracle RAC
- Fast Application Notification
- Fast Connection Failover
- Runtime Connection Load Balancing
- Transparent Application Continuity
- Application Continuity
- Production throughput
- Production latency
- That HikariCP or UCP is universally faster

The optional restart script only shows local behavior while a single database container restarts.

## Prerequisites

Install:

- JDK 21 or newer
- Maven
- Docker with Docker Compose
- k6 installed on the Docker host
- Bash
- curl

Local ports used by default:

- `8080` for Spring Boot
- `1521` for Oracle Database

First startup can take longer because Docker images, database initialization, and Maven dependencies may need to download.

Expected timing:

- Warm run: about 30 to 45 minutes
- First run: about 60 to 90 minutes

## Version basis

The project pins:

- Java: `21`
- Spring Boot: `4.0.6`
- Oracle Spring Boot Starter for UCP: `26.2.0`

The UCP profile uses Oracle UCP classes from the Oracle starter dependency.

## Project layout

```text
oracle-spring-pool-lab/
├── .env.example
├── .gitignore
├── README.md
├── compose.yaml
├── pom.xml
├── load/
│   └── pool-saturation.js
├── scripts/
│   ├── restart-db.sh
│   ├── run-hikari.sh
│   ├── load.sh
│   ├── run-ucp.sh
│   └── start-db.sh
├── setup/
│   └── 01-create-app-user.sh
└── src/
    └── main/
        ├── java/
        │   └── com/oracle/demo/poollab/
        └── resources/
            ├── application-hikari.yml
            ├── application-ucp.yml
            └── application.yml
```

## Prepare local environment values

Copy the example file:

```bash
cp .env.example .env
```

If your extraction process does not preserve executable bits, run:

```bash
chmod +x scripts/*.sh
```

The `.env` file contains local demo placeholders. Do not commit real credentials.

## Oracle AI Database 26ai connection setup

The primary path is the local Oracle Database 26ai Free container started by Docker Compose.

If you already have another accessible Oracle AI Database 26ai environment, override the Spring datasource values instead of changing Java code:

```bash
export SPRING_DATASOURCE_URL='jdbc:oracle:thin:@//<host>:<port>/<service_name>'
export SPRING_DATASOURCE_USERNAME='<username>'
export SPRING_DATASOURCE_PASSWORD='<password>'
```

Use your own database host, port, service name, username, and password. Do not paste real credentials into committed files.

## Start Oracle Database

```bash
scripts/start-db.sh
```

Expected output shape:

```text
Starting Oracle Database container for the pool lab...
First startup can take several minutes while the database initializes.
Waiting for database container health...
Oracle Database is ready.

Local connection values:
  host: localhost
  port: 1521
  service: FREEPDB1
  username: pool_app
```

## Run the HikariCP profile

```bash
scripts/run-hikari.sh
```

In another terminal:

```bash
curl -s http://localhost:8080/health
```

Expected output shape:

```json
{
  "status": "up",
  "profile": "hikari",
  "pool": "hikari-oracle-pool",
  "database": "up",
  "dataSourceClass": "com.zaxxer.hikari.HikariDataSource",
  "error": null,
  "timestamp": "..."
}
```

## Verify one query

```bash
curl -s http://localhost:8080/query
```

Expected output shape:

```json
{
  "status": "ok",
  "profile": "hikari",
  "pool": "hikari-oracle-pool",
  "requestedDelayMs": 0,
  "effectiveDelayMs": 0,
  "acquisitionMs": 3,
  "databaseTime": "...",
  "dataSourceClass": "com.zaxxer.hikari.HikariDataSource",
  "error": null
}
```

`acquisitionMs` measures time spent waiting for a connection from the pool.

## Hold a connection with a delayed query

```bash
curl -s "http://localhost:8080/query-with-delay?ms=1000"
```

Expected output shape:

```json
{
  "status": "ok",
  "profile": "hikari",
  "pool": "hikari-oracle-pool",
  "requestedDelayMs": 1000,
  "effectiveDelayMs": 1000,
  "acquisitionMs": 4,
  "databaseTime": "...",
  "dataSourceClass": "com.zaxxer.hikari.HikariDataSource",
  "error": null
}
```

The delay happens after the connection is borrowed and before it is returned to the pool.

## Mental model before load

Default demo settings:

```text
Pool maximum size: 5
k6 virtual users: 12
Delay per request: 1500 ms
```

Expected behavior:

- The first requests can borrow connections immediately.
- When all connections are checked out, later requests wait.
- If a connection is not returned before the wait timeout, the app returns a controlled `503` response.
- This is intentional local saturation, not a production benchmark.

## Run k6 load against HikariCP

```bash
scripts/load.sh
```

Override settings if needed:

```bash
VUS=12 DURATION=30s DELAY_MS=1500 scripts/load.sh
```

Expected output categories:

```text
checks.........................: ...
http_req_duration..............: ...
http_req_failed................: ...
http_reqs......................: ...
```

During saturation, both `200` and controlled `503` responses can be meaningful.

## Switch to UCP

Stop the Hikari app with `Ctrl+C`, then run:

```bash
scripts/run-ucp.sh
```

Check health:

```bash
curl -s http://localhost:8080/health
```

Expected output shape:

```json
{
  "status": "up",
  "profile": "ucp",
  "pool": "ucp-oracle-pool",
  "database": "up",
  "dataSourceClass": "oracle.ucp.jdbc.PoolDataSourceImpl",
  "error": null,
  "timestamp": "..."
}
```

## Run the same load against UCP

```bash
scripts/load.sh
```

Use the same endpoint and workload shape. Do not compare raw HikariCP and UCP numbers as production performance results.

## Optional: observe local database restart behavior

```bash
scripts/restart-db.sh
```

Expected output shape:

```text
Restarting the local Oracle Database container...
Waiting for database container health...
Oracle Database is ready again.

This was local restart observation only.
It did not validate RAC, FAN, FCF, Runtime Connection Load Balancing,
Transparent Application Continuity, or Application Continuity.
```

## Build validation

Package the project:

```bash
mvn -DskipTests package
```

Expected output category:

```text
[INFO] BUILD SUCCESS
```

## Troubleshooting

### Database startup takes a long time

First startup can take several minutes because the image may need to download and the database must initialize.

The Compose file uses Oracle Container Registry's `container-registry.oracle.com/database/free:latest` image by default. Accept the Oracle Container Registry license terms before the first pull if your Docker installation has not already done so.

### Docker is not running

Start Docker and rerun:

```bash
scripts/start-db.sh
```

### Java version is wrong

JDK 21 or newer is required. Check:

```bash
java -version
```

### Port 8080 is already in use

Stop the currently running Spring Boot app before switching profiles.

### k6 cannot reach the app

The load script defaults to:

```text
http://localhost:8080
```

Run `scripts/load.sh` from the same host where the Spring Boot app is listening on port `8080`. If you intentionally run k6 elsewhere, override it:

```bash
TARGET_URL=http://<reachable-host>:8080 scripts/load.sh
```

### Timeout responses appear during load

That can be expected. The demo intentionally uses a small pool and concurrent delayed requests.

### Hikari and UCP settings are not interchangeable

The Hikari profile and UCP profile use different configuration models. Do not copy Hikari property names into the UCP configuration or UCP settings into the Hikari profile.

## Cleanup

Stop the Spring Boot app with `Ctrl+C`.

Stop containers while keeping the database volume:

```bash
docker compose down
```

Reset the local database volume:

```bash
docker compose down -v
```

This deletes local demo database state.

## Security notes

- Do not commit `.env`.
- Do not commit real credentials.
- Do not print passwords in scripts.
- Do not expose passwords or full JDBC URLs in endpoint responses.
- Use approved secret management for real deployments.
