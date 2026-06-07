package com.oracle.demo.poollab;

import java.time.Duration;
import javax.sql.DataSource;
import oracle.ucp.jdbc.PoolDataSource;
import oracle.ucp.jdbc.PoolDataSourceFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

@Configuration
@Profile("ucp")
public class UcpDataSourceConfig {

    @Bean
    DataSource dataSource(
            @Value("${spring.datasource.url}") String url,
            @Value("${spring.datasource.username}") String username,
            @Value("${spring.datasource.password}") String password,
            @Value("${spring.datasource.ucp.connection-pool-name:ucp-oracle-pool}") String poolName,
            @Value("${spring.datasource.ucp.initial-pool-size:2}") int initialPoolSize,
            @Value("${spring.datasource.ucp.min-pool-size:2}") int minPoolSize,
            @Value("${spring.datasource.ucp.max-pool-size:5}") int maxPoolSize,
            @Value("${spring.datasource.ucp.connection-wait-timeout:2}") long connectionWaitSeconds,
            @Value("${spring.datasource.ucp.validate-connection-on-borrow:true}") boolean validateConnectionOnBorrow
    ) throws Exception {
        PoolDataSource poolDataSource = PoolDataSourceFactory.getPoolDataSource();
        poolDataSource.setConnectionFactoryClassName("oracle.jdbc.datasource.impl.OracleDataSource");
        poolDataSource.setURL(url);
        poolDataSource.setUser(username);
        poolDataSource.setPassword(password);
        poolDataSource.setConnectionPoolName(poolName);
        poolDataSource.setInitialPoolSize(initialPoolSize);
        poolDataSource.setMinPoolSize(minPoolSize);
        poolDataSource.setMaxPoolSize(maxPoolSize);
        poolDataSource.setConnectionWaitDuration(Duration.ofSeconds(connectionWaitSeconds));
        poolDataSource.setValidateConnectionOnBorrow(validateConnectionOnBorrow);
        return poolDataSource;
    }
}
