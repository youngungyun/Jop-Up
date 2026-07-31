import '../models/recorded_audio.dart';
import '../models/stt_result.dart';

abstract interface class SttRepository {
  Future<SttResult> transcribe(RecordedAudio audio);
}
