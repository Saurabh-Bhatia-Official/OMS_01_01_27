package com.oms.app;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.boot.test.context.SpringBootTest;

@SpringBootTest
@EnabledIfEnvironmentVariable(named = "NEON_DB_HOST", matches = ".+")
class ApplicationTests {

    @Test
    void contextLoads() {
    }
}
