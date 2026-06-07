package com.oracle.demo.poollab;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;

@SpringBootApplication
@EnableConfigurationProperties(PoolLabProperties.class)
public class PoolLabApplication {

    public static void main(String[] args) {
        SpringApplication.run(PoolLabApplication.class, args);
    }
}
