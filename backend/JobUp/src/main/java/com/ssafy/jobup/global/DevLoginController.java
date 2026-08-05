package com.ssafy.jobup.global;

import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "Dev", description = "개발용 로그인 API")
@RestController
@RequestMapping("/api/dev/login")
@RequiredArgsConstructor
public class DevLoginController {

    private final DevLoginService devLoginService;

    @Operation(summary = "개발용 로그인")
    @PostMapping("/{role}")
    public LoginResponse devLogin(@PathVariable MemberRole role) {
        return devLoginService.devLogin(role);
    }
}
