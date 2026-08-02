import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../models/recorded_audio.dart';
import 'voice_recorder.dart';

/// 말하는 사람 목소리에 맞춘 녹음 설정.
///
/// 기본값으로 녹음하면 마이크가 방 안 소리를 고루 담는다. 시끄러운 곳에서
/// 쓰는 앱이라 주변 소리가 섞이면 인식이 흔들린다.
///
/// - [AndroidAudioSource.voiceRecognition]: 안드로이드가 음성 인식용으로
///   따로 튜닝해 둔 입력이다. 기기 자체 잡음 억제가 걸리고, 주변 소리까지
///   끌어올리는 자동 이득 보정이 빠진다. 통화용(voiceCommunication)은 에코
///   제거가 세게 들어가 말소리까지 깎여 인식에는 이쪽이 낫다.
/// - [RecordConfig.noiseSuppress]·[RecordConfig.echoCancel]: 기기가 지원하면
///   추가로 켠다. 지원하지 않는 기기에서는 조용히 무시된다.
/// - 16kHz 모노: Whisper가 어차피 16kHz 모노로 되돌려 처리한다. 처음부터
///   맞춰 두면 스테레오로 넓게 담아 주변 소리를 더 얹는 일이 없고, 올려
///   보내는 파일도 작아진다.
///
/// 자동 이득([RecordConfig.autoGain])은 켜지 않는다. 조용할 때 배경 소음을
/// 끌어올려 오히려 주변 소리를 키운다.
const _recordConfig = RecordConfig(
  encoder: AudioEncoder.aacLc,
  sampleRate: 16000,
  numChannels: 1,
  noiseSuppress: true,
  echoCancel: true,
  androidConfig: AndroidRecordConfig(
    audioSource: AndroidAudioSource.voiceRecognition,
  ),
);

class DeviceVoiceRecorder implements VoiceRecorder {
  DeviceVoiceRecorder({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<void> start() async {
    if (!await _recorder.hasPermission()) {
      throw const MicrophonePermissionDeniedException();
    }
    final directory = await getTemporaryDirectory();
    final filename = 'jobup-voice-${DateTime.now().microsecondsSinceEpoch}.m4a';
    final path = '${directory.path}${Platform.pathSeparator}$filename';
    await _recorder.start(_recordConfig, path: path);
  }

  @override
  Future<RecordedAudio> stop() async {
    final path = await _recorder.stop();
    if (path == null) throw const EmptyRecordingException();

    final file = File(path);
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) throw const EmptyRecordingException();
      return RecordedAudio(
        bytes: bytes,
        filename: _filename(path),
        contentType: 'audio/mp4',
      );
    } finally {
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  @override
  Stream<double> get amplitudes => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 90))
      .map((amplitude) => _normalize(amplitude.current));

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() => _recorder.dispose();

  String _filename(String path) => path.split(RegExp(r'[/\\]')).last;

  /// dBFS를 0~1로 편다.
  ///
  /// 0dB가 가장 크고 음수로 갈수록 조용하다. 사람 목소리는 대체로 -45dB 위에서
  /// 잡히므로 그 아래는 무음으로 접고 위쪽 구간만 늘려 쓴다. 전체 범위
  /// (-160~0)를 그대로 쓰면 말을 해도 막대가 거의 움직이지 않는다.
  static double _normalize(double dbfs) {
    if (dbfs.isNaN || dbfs.isInfinite) return 0;
    const floor = -45.0;
    final clamped = dbfs.clamp(floor, 0.0);
    return ((clamped - floor) / -floor).clamp(0.0, 1.0);
  }
}
