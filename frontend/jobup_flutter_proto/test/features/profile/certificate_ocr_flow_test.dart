@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/profile/certificate_ocr_flow_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/ai/data/certificate_file_picker.dart';
import 'package:jobup_flutter_proto/src/features/ai/data/ocr_repository.dart';
import 'package:jobup_flutter_proto/src/features/ai/models/ocr_result.dart';
import 'package:jobup_flutter_proto/src/features/ai/models/picked_certificate_file.dart';
import 'package:jobup_flutter_proto/src/features/ai/providers/ocr_providers.dart';
import 'package:jobup_flutter_proto/src/features/profile/certificate_page.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/mock_certificate_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/providers/certificate_providers.dart';

void main() {
  testWidgets('OCR로 찾은 자격증을 카탈로그 선택값에 반영한다', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          certificateRepositoryProvider.overrideWithValue(
            MockCertificateRepository(),
          ),
          certificateFilePickerProvider.overrideWithValue(
            const _FixedFilePicker(),
          ),
          ocrRepositoryProvider.overrideWithValue(const _FixedOcrRepository()),
        ],
        child: const MaterialApp(home: CertificatePage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('사진·PDF로 자격증 찾기'));
    await tester.pumpAndSettle();

    expect(
      find.text('지게차운전기능사 자격증을 찾았어요. 아래 추가하기를 눌러 주세요.'),
      findsOneWidget,
    );
    final dropdown = tester.widget<DropdownButtonFormField<int>>(
      find.byType(DropdownButtonFormField<int>),
    );
    expect(dropdown.initialValue, 3);
  });
}

class _FixedFilePicker implements CertificateFilePicker {
  const _FixedFilePicker();

  @override
  Future<PickedCertificateFile?> pick() async => const PickedCertificateFile(
    name: 'license.jpg',
    contentType: 'image/jpeg',
    bytes: [1],
  );
}

class _FixedOcrRepository implements OcrRepository {
  const _FixedOcrRepository();

  @override
  Future<OcrResult> recognize(PickedCertificateFile file) async =>
      const OcrResult(certificateNames: ['지게차운전기능사']);
}
