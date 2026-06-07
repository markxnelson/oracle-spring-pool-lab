package com.oracle.demo.poollab;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "poollab")
public class PoolLabProperties {

    private String poolLabel = "unspecified-pool";
    private long maxDelayMs = 5000;

    public String getPoolLabel() {
        return poolLabel;
    }

    public void setPoolLabel(String poolLabel) {
        this.poolLabel = poolLabel;
    }

    public long getMaxDelayMs() {
        return maxDelayMs;
    }

    public void setMaxDelayMs(long maxDelayMs) {
        this.maxDelayMs = maxDelayMs;
    }
}
