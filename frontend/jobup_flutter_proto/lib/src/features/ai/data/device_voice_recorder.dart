import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../models/recorded_audio.dart';
import 'voice_recorder.dart';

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
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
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
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() => _recorder.dispose();

  String _filename(String path) => path.split(RegExp(r'[/\\]')).last;
}
