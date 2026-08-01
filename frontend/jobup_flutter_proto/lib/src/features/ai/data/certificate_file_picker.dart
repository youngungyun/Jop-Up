import 'package:file_picker/file_picker.dart';

import '../models/picked_certificate_file.dart';

abstract interface class CertificateFilePicker {
  Future<PickedCertificateFile?> pick();
}

class DeviceCertificateFilePicker implements CertificateFilePicker {
  const DeviceCertificateFilePicker();

  static const _maxBytes = 10 * 1024 * 1024;

  @override
  Future<PickedCertificateFile?> pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null) return null;

    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw StateError('선택한 파일을 읽지 못했습니다.');
    }
    if (bytes.length > _maxBytes) {
      throw StateError('자격증 파일은 10MB 이하만 선택할 수 있습니다.');
    }
    return PickedCertificateFile(
      name: file.name,
      contentType: _contentType(file.extension),
      bytes: bytes,
    );
  }

  String _contentType(String? extension) => switch (extension?.toLowerCase()) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}
