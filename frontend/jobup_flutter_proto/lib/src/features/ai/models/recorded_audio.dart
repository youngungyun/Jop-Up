import 'dart:typed_data';

class RecordedAudio {
  const RecordedAudio({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });

  final Uint8List bytes;
  final String filename;
  final String contentType;
}
