import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/device_voice_recorder.dart';
import '../data/http_stt_repository.dart';
import '../data/stt_repository.dart';
import '../data/voice_recorder.dart';

final sttRepositoryProvider = Provider<SttRepository>(
  (ref) => HttpSttRepository(apiClient: ref.watch(apiClientProvider)),
  name: 'sttRepositoryProvider',
);

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final recorder = DeviceVoiceRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
}, name: 'voiceRecorderProvider');
