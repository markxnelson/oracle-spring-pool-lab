package com.oracle.demo.poollab;

public record PoolResponse(
        String status,
        String profile,
        String pool,
        long requestedDelayMs,
        long effectiveDelayMs,
        long acquisitionMs,
        String databaseTime,
        String dataSourceClass,
        String error
) {
}
