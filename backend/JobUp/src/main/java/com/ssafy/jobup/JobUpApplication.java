package com.ssafy.jobup;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.EnableAsync;

@SpringBootApplication
@ConfigurationPropertiesScan // JwtProperties 등 @ConfigurationProperties record 바인딩
@EnableScheduling // 공고 자동 마감 등 주기 작업에 필요
@EnableAsync
public class JobUpApplication {

    public static void main(String[] args) {
        SpringApplication.run(JobUpApplication.class, args);
    }

}
