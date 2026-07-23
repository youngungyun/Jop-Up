import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/employer/job_posting_form_page.dart';

void main() {
  group('validateRequiredText', () {
    test('빈 값이면 메시지를 반환한다', () {
      expect(validateRequiredText('', message: '필수입니다'), '필수입니다');
      expect(validateRequiredText('   ', message: '필수입니다'), '필수입니다');
      expect(validateRequiredText(null, message: '필수입니다'), '필수입니다');
    });

    test('값이 있으면 통과한다', () {
      expect(validateRequiredText('포장 보조', message: '필수입니다'), isNull);
    });
  });

  group('validatePositiveInteger', () {
    String? validate(String? value) => validatePositiveInteger(
      value,
      emptyMessage: '입력해 주세요',
      invalidMessage: '0보다 큰 숫자로 입력해 주세요',
    );

    test('빈 값이면 emptyMessage를 반환한다', () {
      expect(validate(''), '입력해 주세요');
      expect(validate(null), '입력해 주세요');
    });

    test('0 이하이거나 숫자가 아니면 invalidMessage를 반환한다', () {
      expect(validate('0'), '0보다 큰 숫자로 입력해 주세요');
      expect(validate('-3'), '0보다 큰 숫자로 입력해 주세요');
      expect(validate('abc'), '0보다 큰 숫자로 입력해 주세요');
    });

    test('1 이상 숫자는 통과한다', () {
      expect(validate('1'), isNull);
      expect(validate('12000'), isNull);
    });
  });

  group('validateOptionalTrustScore', () {
    test('빈 값은 선택 입력이므로 통과한다', () {
      expect(validateOptionalTrustScore(''), isNull);
      expect(validateOptionalTrustScore(null), isNull);
    });

    test('0~100 범위 밖이면 오류 메시지를 반환한다', () {
      expect(validateOptionalTrustScore('-1'), isNotNull);
      expect(validateOptionalTrustScore('101'), isNotNull);
      expect(validateOptionalTrustScore('abc'), isNotNull);
    });

    test('0~100 범위 안이면 통과한다', () {
      expect(validateOptionalTrustScore('0'), isNull);
      expect(validateOptionalTrustScore('70'), isNull);
      expect(validateOptionalTrustScore('100'), isNull);
    });
  });
}
