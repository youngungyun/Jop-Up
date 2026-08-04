package com.ssafy.jobup.domain.ai.service;

import com.ssafy.jobup.domain.ai.dto.AgentContextRequest;
import com.ssafy.jobup.domain.ai.dto.AgentDistrict;
import com.ssafy.jobup.domain.ai.dto.AgentMessageRequest;
import com.ssafy.jobup.domain.ai.dto.AgentMessageResponse;
import com.ssafy.jobup.domain.ai.dto.FastApiAgentMessageRequest;
import com.ssafy.jobup.domain.ai.exception.AiAgentServiceFailedException;
import com.ssafy.jobup.domain.ai.exception.AiAgentServiceTimeoutException;
import com.ssafy.jobup.domain.interestdistrict.service.InterestDistrictService;
import com.ssafy.jobup.domain.profile.certification.entity.VerifyStatus;
import com.ssafy.jobup.domain.profile.dto.response.ModuleProfileResponse;
import com.ssafy.jobup.domain.profile.service.ProfileService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.net.SocketTimeoutException;

/** 인증된 회원의 프로필을 AI 컨텍스트로 바꾸고 FastAPI 에이전트에 전달한다. */
@Slf4j
@Service
public class AiAgentService {

    private static final String SERVICE_KEY_HEADER = "X-AI-Service-Key";

    private final ProfileService profileService;
    private final InterestDistrictService interestDistrictService;
    private final RestClient restClient;
    private final String internalApiKey;

    public AiAgentService(
            ProfileService profileService,
            InterestDistrictService interestDistrictService,
            @Qualifier("aiAgentRestClient") RestClient restClient,
            @Value("${ai.internal-api-key:}") String internalApiKey) {
        this.profileService = profileService;
        this.interestDistrictService = interestDistrictService;
        this.restClient = restClient;
        this.internalApiKey = internalApiKey;
    }

    public AgentMessageResponse start(Long memberId) {
        return request("/api/internal/agent/start", buildContext(memberId));
    }

    public AgentMessageResponse message(Long memberId, AgentMessageRequest request) {
        return request(
                "/api/internal/agent/messages",
                new FastApiAgentMessageRequest(
                        buildContext(memberId), request.message(), request.searchDraft(), request.lastQuestion())
        );
    }

    private AgentContextRequest buildContext(Long memberId) {
        ModuleProfileResponse profile = profileService.getMemberModuleProfiles(memberId);
        return new AgentContextRequest(
                interestDistrictService.getAll(memberId).stream()
                        .map(district -> new AgentDistrict(district.sido() + " " + district.sigungu(), district.sigunguCode()))
                        .toList(),
                profile.experienceList().stream().map(experience -> experience.details()).toList(),
                profile.certificationList().stream()
                        .filter(certification -> certification.verifyStatus() == VerifyStatus.VERIFIED)
                        .map(certification -> certification.name())
                        .toList(),
                profile.certificationList().stream()
                        .filter(certification -> certification.verifyStatus() == VerifyStatus.VERIFIED)
                        .map(certification -> certification.certificationId())
                        .toList(),
                profile.preferWorkTimeList().stream().map(workTime -> workTime.details()).toList(),
                profile.preferWorkConditionList().stream().map(workCondition -> workCondition.details()).toList(),
                profile.preferWorkConditionList().stream().map(workCondition -> workCondition.workConditionId()).toList()
        );
    }

    private AgentMessageResponse request(String path, Object body) {
        if (internalApiKey.isBlank()) {
            log.error("AI_INTERNAL_API_KEY가 설정되지 않았습니다.");
            throw new AiAgentServiceFailedException();
        }
        try {
            AgentMessageResponse response = restClient.post()
                    .uri(path)
                    .header(SERVICE_KEY_HEADER, internalApiKey)
                    .body(body)
                    .retrieve()
                    .body(AgentMessageResponse.class);
            if (response == null) {
                throw new AiAgentServiceFailedException();
            }
            return response;
        } catch (ResourceAccessException error) {
            if (error.getCause() instanceof SocketTimeoutException) {
                throw new AiAgentServiceTimeoutException();
            }
            log.warn("FastAPI 에이전트 연결 실패", error);
            throw new AiAgentServiceFailedException();
        } catch (RestClientException error) {
            log.warn("FastAPI 에이전트 호출 실패", error);
            throw new AiAgentServiceFailedException();
        }
    }
}
