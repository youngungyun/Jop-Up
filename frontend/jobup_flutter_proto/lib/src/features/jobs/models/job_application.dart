sealed class JobApplicationOutcome {
  const JobApplicationOutcome();
}

class JobApplicationConfirmed extends JobApplicationOutcome {
  const JobApplicationConfirmed({
    required this.applicationId,
    this.message = '신청과 동시에 근무가 확정됐어요.',
  });

  final String applicationId;
  final String message;
}

class JobApplicationWaitlisted extends JobApplicationOutcome {
  const JobApplicationWaitlisted({
    required this.applicationId,
    required this.position,
    this.message = '자리가 나면 순서대로 알려드릴게요.',
  });

  final String applicationId;
  final int position;
  final String message;
}

class JobApplicationUnavailable extends JobApplicationOutcome {
  const JobApplicationUnavailable({required this.reason});

  final String reason;
}

class JobApplicationCancelled extends JobApplicationOutcome {
  const JobApplicationCancelled({
    this.message = '신청을 취소했어요.',
    this.penaltyNotice,
  });

  final String message;
  final String? penaltyNotice;
}
