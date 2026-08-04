/// 퇴근 후 상호 평가에서, 한 근무 기록에 대해 내가 어떤 설문을 써야 하는지.
/// 백엔드 `SurveyRole`과 문자열로 맞춘다.
enum SurveyRole {
  /// 근로자로서 구인자·근무를 평가 → POST /api/survey/worker
  worker,

  /// 구인자로서 근로자를 평가 → POST /api/survey/employer
  employer;

  static SurveyRole fromWire(String value) => switch (value) {
    'WORKER' => SurveyRole.worker,
    'EMPLOYER' => SurveyRole.employer,
    // 알 수 없는 값은 근로자 설문으로 안전하게 처리(문항만 다를 뿐 흐름은 같다).
    _ => SurveyRole.worker,
  };

  String get label => switch (this) {
    SurveyRole.worker => '구인자 평가',
    SurveyRole.employer => '근로자 평가',
  };
}

/// 아직 작성하지 않은 평가 대기 설문 한 건. `GET /api/survey/pending` 응답.
class PendingSurvey {
  const PendingSurvey({
    required this.attendanceRecordId,
    required this.jobPostId,
    required this.jobTitle,
    required this.role,
    this.deadline,
  });

  /// 설문 제출에 사용하는 근무 기록 ID.
  final int attendanceRecordId;
  final int jobPostId;
  final String jobTitle;
  final SurveyRole role;

  /// 응답 마감 시각. 이후 미응답은 서버가 자동으로 최고점 처리한다.
  final DateTime? deadline;

  factory PendingSurvey.fromJson(Map<String, Object?> json) => PendingSurvey(
    attendanceRecordId: (json['attendanceRecordId'] as num).toInt(),
    jobPostId: (json['jobPostId'] as num).toInt(),
    jobTitle: json['jobTitle'] as String? ?? '',
    role: SurveyRole.fromWire(json['role'] as String? ?? ''),
    deadline: DateTime.tryParse(json['deadline'] as String? ?? '')?.toLocal(),
  );
}

/// 설문 한 문항. 화면 문구와 제출 시 쓰는 백엔드 필드명을 함께 들고 있다.
class SurveyQuestion {
  const SurveyQuestion({required this.field, required this.text});

  /// 제출 body의 키(백엔드 boolean 필드명).
  final String field;

  /// 사용자에게 보여줄 질문.
  final String text;
}

/// 역할별 3개 문항 정의. 백엔드 필드명과 1:1로 맞춘다.
const _workerQuestions = [
  SurveyQuestion(field: 'jobMatchedPosting', text: '공고 내용과 실제 업무가 일치했나요?'),
  SurveyQuestion(field: 'finishedOnTime', text: '근무가 예정된 시간에 맞춰 끝났나요?'),
  SurveyQuestion(field: 'wasFriendly', text: '구인자가 친절하고 존중해 줬나요?'),
];

const _employerQuestions = [
  SurveyQuestion(field: 'workedDiligently', text: '맡은 일을 성실하게 했나요?'),
  SurveyQuestion(field: 'wouldRehire', text: '이 근로자와 다시 함께 일하고 싶나요?'),
  SurveyQuestion(field: 'arrivedOnTime', text: '약속한 시간에 출근했나요?'),
];

List<SurveyQuestion> surveyQuestionsFor(SurveyRole role) => switch (role) {
  SurveyRole.worker => _workerQuestions,
  SurveyRole.employer => _employerQuestions,
};
