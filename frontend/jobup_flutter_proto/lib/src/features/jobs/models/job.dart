enum JobFilter {
  all('전체'),
  today('오늘'),
  morning('오전'),
  available('신청 가능');

  const JobFilter(this.label);

  final String label;
}

class Job {
  const Job({
    required this.id,
    required this.type,
    required this.day,
    required this.distance,
    required this.title,
    required this.time,
    required this.pay,
    required this.remainingSlots,
    required this.filters,
    required this.place,
    required this.task,
  });

  final String id;
  final String type;
  final String day;
  final String distance;
  final String title;
  final String time;
  final String pay;
  final int remainingSlots;
  final Set<JobFilter> filters;
  final String place;
  final String task;

  String get remainingSlotsLabel => '$remainingSlots자리 남음';
}
