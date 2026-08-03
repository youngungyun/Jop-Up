import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/certificate_file_picker.dart';
import '../data/http_ocr_repository.dart';
import '../data/ocr_repository.dart';

final ocrRepositoryProvider = Provider<OcrRepository>(
  (ref) => HttpOcrRepository(apiClient: ref.watch(apiClientProvider)),
  name: 'ocrRepositoryProvider',
);

final certificateFilePickerProvider = Provider<CertificateFilePicker>(
  (ref) => const DeviceCertificateFilePicker(),
  name: 'certificateFilePickerProvider',
);
