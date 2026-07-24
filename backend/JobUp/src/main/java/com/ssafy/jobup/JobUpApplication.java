package com.ssafy.jobup;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling // 공고 자동 마감 등 주기 작업에 필요
public class JobUpApplication {

    public static void main(String[] args) {
        SpringApplication.run(JobUpApplication.class, args);
    }

}
