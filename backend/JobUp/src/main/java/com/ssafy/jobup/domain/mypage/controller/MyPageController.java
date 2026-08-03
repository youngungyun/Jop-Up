package com.ssafy.jobup.domain.mypage.controller;

import com.ssafy.jobup.domain.mypage.dto.response.MyPageResponse;
import com.ssafy.jobup.domain.mypage.service.MyPageService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "My Page", description = "내 정보 통합 API")
@RestController
@RequestMapping("/api/mypage")
@RequiredArgsConstructor
public class MyPageController {

    private final MyPageService myPageService;

    @GetMapping
    public MyPageResponse getMyPageInfo(
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        return myPageService.getMyInfo(principal.memberId());
    }
}
