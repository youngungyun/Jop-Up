package com.ssafy.jobup.domain.mypage.service;

import com.ssafy.jobup.domain.attendance.record.service.AttendanceRecordService;
import com.ssafy.jobup.domain.interestdistrict.dto.InterestDistrictResponse;
import com.ssafy.jobup.domain.interestdistrict.entity.InterestDistrict;
import com.ssafy.jobup.domain.interestdistrict.service.InterestDistrictService;
import com.ssafy.jobup.domain.member.service.MemberService;
import com.ssafy.jobup.domain.mypage.dto.response.MyPageResponse;
import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.certification.service.ProfileCertificationService;
import com.ssafy.jobup.domain.profile.experience.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.experience.service.ProfileExperienceService;
import com.ssafy.jobup.domain.profile.introduction.service.ProfileIntroductionService;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.workpreference.service.PreferWorkConditionService;
import com.ssafy.jobup.domain.profile.workpreference.service.PreferWorkTimeService;
import com.ssafy.jobup.domain.trust.service.TrustScoreService;
import com.ssafy.jobup.domain.wallet.service.WalletService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class MyPageService {

    private final MemberService memberService;
    private final AttendanceRecordService attendanceRecordService;
    private final TrustScoreService trustScoreService;
    private final WalletService walletService;
    private final InterestDistrictService interestDistrictService;
    private final ProfileCertificationService certificationService;
    private final ProfileExperienceService experienceService;
    private final PreferWorkConditionService workConditionService;
    private final PreferWorkTimeService workTimeService;
    private final ProfileIntroductionService introductionService;

    @Transactional(readOnly = true)
    public MyPageResponse getMyInfo(Long memberId) {
        String name = memberService.getMyInfo(memberId).name();
        Integer workCount = attendanceRecordService.getTotalWorkCount(memberId);
        Integer workCompletedRatio = attendanceRecordService.getCompletedWorkRatio(memberId, workCount);
        Integer trustScore = trustScoreService.getMyTrustScore(memberId).trustScore();
        Long balance = walletService.getMyBalance(memberId).balance();
        List<InterestDistrictResponse> interestDistrictList = interestDistrictService.getAll(memberId);
        List<CertificationResponse> certificationResponseList = certificationService.getCertificationList(memberId);
        List<ExperienceResponse> experienceResponseList = experienceService.getExperienceList(memberId);
        List<WorkTimeResponse> workTimeResponseList = workTimeService.getPreferWorkTimeList(memberId);
        List<WorkConditionResponse> workConditionResponseList = workConditionService.getPreferWorkConditionList(memberId);
        String introduction = introductionService.getIntroduction(memberId).introduction();

        return MyPageResponse.builder()
                .name(name)
                .workCount(workCount)
                .workCompleteRatio(workCompletedRatio)
                .trustScore(trustScore)
                .balance(balance)
                .interestDistrictList(interestDistrictList)
                .certificationsList(certificationResponseList)
                .experienceResponsesList(experienceResponseList)
                .preferWorkTimeList(workTimeResponseList)
                .preferWorkConditionList(workConditionResponseList)
                .introduction(introduction)
                .build();
    }
}
