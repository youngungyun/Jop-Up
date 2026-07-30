import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/address/models/address.dart';
import 'package:jobup_flutter_proto/src/features/employer/job_posting_form_page.dart';

void main() {
  const selectedAddress = AddressSuggestion(
    roadAddress: '광주광역시 광산구 하남산단6번로 100',
    jibunAddress: '광주광역시 광산구 하남동 1234',
    zipCode: '62224',
    bcode: '2920011000',
    sigunguCode: '29200',
    sido: '광주광역시',
    sigungu: '광산구',
  );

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

  group('validateSelectedWorkLocation', () {
    test('빈 값은 근무 장소 입력 오류를 반환한다', () {
      expect(
        validateSelectedWorkLocation('', selectedAddress: null),
        '근무 장소를 입력해 주세요.',
      );
    });

    test('직접 입력만 하고 검색 결과를 고르지 않으면 오류를 반환한다', () {
      expect(
        validateSelectedWorkLocation('테스트 장소', selectedAddress: null),
        '검색 결과에서 근무 장소를 선택해 주세요.',
      );
    });

    test('검색 결과의 도로명 주소를 그대로 선택하면 통과한다', () {
      expect(
        validateSelectedWorkLocation(
          selectedAddress.roadAddress,
          selectedAddress: selectedAddress,
        ),
        isNull,
      );
    });

    test('선택한 뒤 주소 문자열을 수정하면 다시 선택해야 한다', () {
      expect(
        validateSelectedWorkLocation(
          '${selectedAddress.roadAddress} 수정',
          selectedAddress: selectedAddress,
        ),
        '검색 결과에서 근무 장소를 선택해 주세요.',
      );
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
