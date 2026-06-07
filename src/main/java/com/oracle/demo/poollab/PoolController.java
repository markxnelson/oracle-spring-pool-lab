package com.oracle.demo.poollab;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.util.Arrays;
import javax.sql.DataSource;
import org.springframework.core.env.Environment;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class PoolController {

    private static final String DATABASE_TIME_QUERY = "select systimestamp from dual";

    private final DataSource dataSource;
    private final Environment environment;
    private final PoolLabProperties properties;

    public PoolController(
            DataSource dataSource,
            Environment environment,
            PoolLabProperties properties
    ) {
        this.dataSource = dataSource;
        this.environment = environment;
        this.properties = properties;
    }

    @GetMapping("/health")
    public ResponseEntity<PoolHealthResponse> health() {
        try (Connection connection = dataSource.getConnection()) {
            queryDatabaseTime(connection);
            return ResponseEntity.ok(new PoolHealthResponse(
                    "up",
                    activeProfile(),
                    properties.getPoolLabel(),
                    "up",
                    dataSource.getClass().getName(),
                    null,
                    Instant.now()
            ));
        } catch (SQLException ex) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(new PoolHealthResponse(
                            "down",
                            activeProfile(),
                            properties.getPoolLabel(),
                            "unavailable",
                            dataSource.getClass().getName(),
                            sanitizedError(ex),
                            Instant.now()
                    ));
        }
    }

    @GetMapping("/query")
    public ResponseEntity<PoolResponse> query() {
        return executeQuery(0);
    }

    @GetMapping("/query-with-delay")
    public ResponseEntity<PoolResponse> queryWithDelay(
            @RequestParam(name = "ms", defaultValue = "1000") long requestedDelayMs
    ) {
        return executeQuery(requestedDelayMs);
    }

    private ResponseEntity<PoolResponse> executeQuery(long requestedDelayMs) {
        long effectiveDelayMs = Math.max(0, Math.min(requestedDelayMs, properties.getMaxDelayMs()));
        long start = System.nanoTime();

        try (Connection connection = dataSource.getConnection()) {
            long acquisitionMs = elapsedMs(start);

            if (effectiveDelayMs > 0) {
                Thread.sleep(effectiveDelayMs);
            }

            String databaseTime = queryDatabaseTime(connection);
            return ResponseEntity.ok(new PoolResponse(
                    "ok",
                    activeProfile(),
                    properties.getPoolLabel(),
                    requestedDelayMs,
                    effectiveDelayMs,
                    acquisitionMs,
                    databaseTime,
                    dataSource.getClass().getName(),
                    null
            ));
        } catch (SQLException ex) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(new PoolResponse(
                            "connection_acquisition_failed",
                            activeProfile(),
                            properties.getPoolLabel(),
                            requestedDelayMs,
                            effectiveDelayMs,
                            elapsedMs(start),
                            null,
                            dataSource.getClass().getName(),
                            sanitizedError(ex)
                    ));
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(new PoolResponse(
                            "interrupted",
                            activeProfile(),
                            properties.getPoolLabel(),
                            requestedDelayMs,
                            effectiveDelayMs,
                            elapsedMs(start),
                            null,
                            dataSource.getClass().getName(),
                            "Request interrupted while holding a pooled connection"
                    ));
        }
    }

    private String queryDatabaseTime(Connection connection) throws SQLException {
        try (PreparedStatement statement = connection.prepareStatement(DATABASE_TIME_QUERY);
             ResultSet resultSet = statement.executeQuery()) {
            if (resultSet.next()) {
                return resultSet.getString(1);
            }
            return null;
        }
    }

    private long elapsedMs(long startNanos) {
        return (System.nanoTime() - startNanos) / 1_000_000;
    }

    private String activeProfile() {
        return Arrays.stream(environment.getActiveProfiles())
                .findFirst()
                .orElse("default");
    }

    private String sanitizedError(Exception ex) {
        String message = ex.getMessage();
        if (message == null || message.isBlank()) {
            return ex.getClass().getSimpleName();
        }
        return message.replaceAll("(?i)(password=)[^\\s;]+", "$1[redacted]");
    }
}
