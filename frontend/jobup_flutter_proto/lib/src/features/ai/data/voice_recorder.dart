import '../models/recorded_audio.dart';

abstract interface class VoiceRecorder {
  Future<void> start();

  Future<RecordedAudio> stop();

  Future<void> cancel();

  Future<void> dispose();

  /// 녹음 중 입력 세기를 0(무음)~1(가장 큼)로 흘려보낸다.
  ///
  /// 화면의 파형이 실제 목소리에 반응하려면 원본 세기가 필요하다. 꾸며 낸
  /// 물결만 그리면 말을 하든 안 하든 똑같이 움직여, 마이크가 잡히고 있는지
  /// 사용자가 알 수 없다.
  Stream<double> get amplitudes;
}

class MicrophonePermissionDeniedException implements Exception {
  const MicrophonePermissionDeniedException();
}

class EmptyRecordingException implements Exception {
  const EmptyRecordingException();
}
