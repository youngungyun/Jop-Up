enum JobFilter {
  all('전체'),
  today('오늘'),
  morning('오전'),
  available('신청 가능한 일만');

  const JobFilter(this.label);

  final String label;
}

class Job {
  const Job({
    required this.id,
    required this.type,
    required this.day,
    required this.district,
    required this.title,
    required this.time,
    required this.pay,
    required this.recruitCount,
    required this.remainingSlots,
    required this.filters,
    required this.place,
    required this.task,
    required this.qualifications,
    this.employerDisplayName = '',
    this.employerVerified = false,
  });

  final String id;
  final String type;
  final String day;
  final String district;
  final String title;
  final String time;
  final String pay;
  final int recruitCount;
  final int remainingSlots;
  final Set<JobFilter> filters;
  final String place;
  final String task;
  final List<String> qualifications;
  final String employerDisplayName;
  final bool employerVerified;

  String get remainingSlotsLabel => '$remainingSlots자리 남음';
  String get recruitStatusLabel => '정원 $recruitCount명 · $remainingSlots자리 남음';
}
