package com.moneywise;

import com.moneywise.config.MoneyWiseProperties;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;

@SpringBootApplication
@EnableConfigurationProperties(MoneyWiseProperties.class)
public class MoneyWiseApplication {
    public static void main(String[] args) {
        SpringApplication.run(MoneyWiseApplication.class, args);
    }
}
