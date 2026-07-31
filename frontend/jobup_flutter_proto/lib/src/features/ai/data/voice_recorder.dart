import '../models/recorded_audio.dart';

abstract interface class VoiceRecorder {
  Future<void> start();

  Future<RecordedAudio> stop();

  Future<void> cancel();

  Future<void> dispose();
}

class MicrophonePermissionDeniedException implements Exception {
  const MicrophonePermissionDeniedException();
}

class EmptyRecordingException implements Exception {
  const EmptyRecordingException();
}
