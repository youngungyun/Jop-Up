package com.ssafy.jobup.domain.jobpost.service;

import com.ssafy.jobup.domain.application.service.ApplicationService;
import com.ssafy.jobup.domain.attendance.code.service.AttendanceCodeService;
import com.ssafy.jobup.domain.interestdistrict.service.InterestDistrictService;
import com.ssafy.jobup.domain.jobpost.dto.JobPostSearchCondition;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.notification.NotificationSender;
import com.ssafy.jobup.domain.profile.certification.repository.CertificationRepository;
import com.ssafy.jobup.domain.profile.workpreference.repository.WorkConditionRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.doReturn;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.spy;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class JobPostServiceTest {

    private static final Long MEMBER_ID = 1L;

    @Mock
    private JobPostRepository jobPostRepository;
    @Mock
    private InterestDistrictService interestDistrictService;
    @Mock
    private WorkConditionRepository workConditionRepository;
    @Mock
    private CertificationRepository certificationRepository;
    @Mock
    private AttendanceCodeService attendanceCodeService;
    @Mock
    private ApplicationService applicationService;
    @Mock
    private NotificationSender notificationSender;

    private JobPostService jobPostService;

    @BeforeEach
    void setUp() {
        jobPostService = spy(new JobPostService(
                jobPostRepository,
                interestDistrictService,
                workConditionRepository,
                certificationRepository,
                attendanceCodeService,
                applicationService,
                notificationSender
        ));
        doReturn(List.of()).when(jobPostService).search(any(JobPostSearchCondition.class));
    }

    @Test
    @DisplayName("searchByMemberInterest - sigunguCode가 있으면 선택 지역만 검색한다")
    void searchByMemberInterest_sigunguCodeProvided_searchesSelectedDistrict() {
        jobPostService.searchByMemberInterest(
                MEMBER_ID, " 29200 ", null, null, null,
                null, null, null, null
        );

        JobPostSearchCondition condition = capturedSearchCondition();
        assertThat(condition.sigunguCodes()).containsExactly("29200");
        verify(interestDistrictService, never()).getSigunguCodes(MEMBER_ID);
    }

    @Test
    @DisplayName("searchByMemberInterest - sigunguCode가 없으면 회원 관심 지역 전체를 검색한다")
    void searchByMemberInterest_sigunguCodeMissing_searchesAllInterestDistricts() {
        given(interestDistrictService.getSigunguCodes(MEMBER_ID))
                .willReturn(List.of("29110", "29200"));

        jobPostService.searchByMemberInterest(
                MEMBER_ID, null, null, null, null,
                null, null, null, null
        );

        assertThat(capturedSearchCondition().sigunguCodes())
                .containsExactly("29110", "29200");
    }

    private JobPostSearchCondition capturedSearchCondition() {
        ArgumentCaptor<JobPostSearchCondition> captor =
                ArgumentCaptor.forClass(JobPostSearchCondition.class);
        verify(jobPostService).search(captor.capture());
        return captor.getValue();
    }
}
