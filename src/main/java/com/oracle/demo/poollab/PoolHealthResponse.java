package com.oracle.demo.poollab;

import java.time.Instant;

public record PoolHealthResponse(
        String status,
        String profile,
        String pool,
        String database,
        String dataSourceClass,
        String error,
        Instant timestamp
) {
}
