import '../../../app/app_router.dart';
import '../../jobs/widgets/voice_assistant_mascot.dart';

/// 프로필 등록 안내가 짚어 주는 항목들.
///
/// 순서는 화면에 놓인 순서와 같아야 한다. 안내가 아래에서 위로 튀면 사용자가
/// 무엇을 보고 있는지 잃는다.
enum ProfileTutorialStep {
  interestDistrict,
  certificate,
  workExperience,
  availability;

  /// 이 단계에서 비서가 취하는 표정.
  ///
  /// 첫 단계는 인사(idle), 가운데는 설명(answering), 마지막은 "이제 찾아
  /// 드릴게요"라는 예고(searching)로 이어진다.
  VoiceAssistantState get mascotState => switch (this) {
    ProfileTutorialStep.interestDistrict => VoiceAssistantState.idle,
    ProfileTutorialStep.certificate => VoiceAssistantState.answering,
    ProfileTutorialStep.workExperience => VoiceAssistantState.answering,
    ProfileTutorialStep.availability => VoiceAssistantState.searching,
  };

  /// 무엇을 하자고 권하는 한 마디.
  ///
  /// 설명만 늘어놓지 않고 물음으로 끝맺는다. 읽고 넘기는 안내가 아니라 지금
  /// 같이 채워 보자는 제안이어야 해서다.
  String get message => switch (this) {
    ProfileTutorialStep.interestDistrict =>
      '안녕하세요, 잡업 도우미예요.\n일하고 싶은 동네를 넣어 볼까요?',
    ProfileTutorialStep.certificate => '자격증이나 면허가 있으면\n같이 넣어 볼까요?',
    ProfileTutorialStep.workExperience => '해보신 일을 적어 볼까요?',
    ProfileTutorialStep.availability => '언제 일하실 수 있는지\n알려 주실래요?',
  };

  /// 권유를 받아들였을 때 얻는 것. 왜 채워야 하는지 한 줄로 덧붙인다.
  String get benefit => switch (this) {
    ProfileTutorialStep.interestDistrict => '그 동네 일자리부터 보여드려요.',
    ProfileTutorialStep.certificate => '자격증이 필요한 일자리도 신청할 수 있어요.',
    ProfileTutorialStep.workExperience => '사장님이 믿고 뽑기 쉬워져요.',
    ProfileTutorialStep.availability => '그 시간에 맞는 일자리만 골라 드려요.',
  };

  /// 등록 화면으로 데려가는 버튼 문구.
  String get actionLabel => switch (this) {
    ProfileTutorialStep.interestDistrict => '동네 넣으러 가기',
    ProfileTutorialStep.certificate => '자격증 넣으러 가기',
    ProfileTutorialStep.workExperience => '경험 적으러 가기',
    ProfileTutorialStep.availability => '시간 정하러 가기',
  };

  /// 이 항목을 실제로 채우는 화면.
  String get route => switch (this) {
    ProfileTutorialStep.interestDistrict => AppRoutes.profileInterestDistricts,
    ProfileTutorialStep.certificate => AppRoutes.profileCertificate,
    ProfileTutorialStep.workExperience => AppRoutes.profileWorkExperience,
    ProfileTutorialStep.availability => AppRoutes.profileAvailability,
  };

  /// 안내 말풍선과 스포트라이트를 테스트에서 집기 위한 키 접미사.
  String get keySuffix => name;
}
