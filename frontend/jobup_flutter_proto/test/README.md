# 잡업 Flutter 테스트 사용 안내

## 1. 목적

`test`는 앱 기반 계약, 중앙 라우팅, 핵심 사용자 흐름과 화면 안정성을 검증하는 테스트 모음임. `test/debug`은 기능 구현 중 발생하는 문제를 빠르게 재현하고 원인을 좁히기 위한 진단용 테스트를 담당함.

다음 항목을 자동으로 확인함.

- 앱이 빌드 예외 없이 시작되는지 확인함
- 하단 탭과 일자리 필터 같은 주요 상호작용이 정상 동작하는지 확인함
- 여러 화면 너비에서 `RenderFlex overflow` 등의 레이아웃 예외가 발생하는지 확인함
- 목 데이터에 빈 값, 잘못된 형식, 중복 값이 존재하는지 확인함
- 이름 기반 경로와 잘못된 경로 복구가 정상 동작하는지 확인함
- API 설정, 응답 판별, 토큰 저장소, 공고 Repository의 기본 계약을 확인함
- 신청 결과 분기, 취소, 오류 재시도와 중복 요청 방지를 확인함
- 테스트 동작 전후에 디버그 로그를 출력하여 실패 단계를 식별함
- 로그인 화면의 역할 선택에 따라 구직자·구인자 홈으로 올바르게 진입하는지 확인함
- 고용주 공고 등록·관리 흐름과 마감·취소 중복 요청 방지가 정상 동작하는지 확인함

## 2. 파일 구성

```text
test/
├─ widget_test.dart
├─ README.md
├─ app/
│  └─ app_router_test.dart
├─ core/
│  └─ app_foundation_test.dart
├─ features/
│  ├─ jobs/
│     ├─ job_application_providers_test.dart
│     ├─ job_application_result_test.dart
│     └─ job_providers_test.dart
│  └─ employer/
│     ├─ employer_job_posting_providers_test.dart
│     └─ job_posting_form_validation_test.dart
└─ debug/
   ├─ debug_test_harness.dart
   ├─ app_smoke_debug_test.dart
   ├─ job_application_flow_test.dart
   ├─ voice_search_flow_test.dart
   ├─ notifications_flow_test.dart
   ├─ schedule_flow_test.dart
   ├─ profile_flow_test.dart
   ├─ accessibility_debug_test.dart
   ├─ responsive_layout_debug_test.dart
   ├─ mock_jobs_debug_test.dart
   └─ employer_job_posting_flow_test.dart
```

각 파일의 역할은 다음과 같음.

| 파일 | 역할 |
| --- | --- |
| `widget_test.dart` | 홈 표시, 하단 탭 이동, 공고 필터의 기본 회귀 동작을 확인함 |
| `app/app_router_test.dart` | 이름 기반 프로필 경로와 알 수 없는 경로의 홈 복구 화면을 확인함 |
| `core/app_foundation_test.dart` | API 설정·응답, 인증 토큰 저장소, Mock 공고 Repository 계약을 확인함 |
| `features/jobs/job_providers_test.dart` | Provider override, 필터 변경에 따른 재조회, Repository 오류의 `AsyncError` 변환을 확인함 |
| `features/jobs/job_application_providers_test.dart` | 신청 중 중복 요청 방지와 실패 요청 재시도를 확인함 |
| `features/jobs/job_application_result_test.dart` | 대기 순번·신청 불가·취소·오류 재시도 화면을 확인함 |
| `features/employer/employer_job_posting_providers_test.dart` | Provider override, 공고 작성·마감·취소에 따른 목록 상태 변화, 동시 중복 마감·취소 요청 가드를 확인함 |
| `features/employer/job_posting_form_validation_test.dart` | 공고 작성 폼 검증 순수 함수의 필수값·형식·숫자 범위를 확인함 |
| `debug_test_harness.dart` | 앱 부팅, 화면 크기 설정, 단계별 로그, Flutter 예외 확인, 화면 문구 출력을 담당함 |
| `app_smoke_debug_test.dart` | 앱 시작, 하단 탭 이동, 일자리 필터 동작을 확인함 |
| `job_application_flow_test.dart` | 일자리 상세, 신청 확인, 확정, 취소, 홈 복귀 흐름을 확인함 |
| `voice_search_flow_test.dart` | 음성 듣기 상태와 추천 문장 필터 적용을 확인함 |
| `notifications_flow_test.dart` | 모두 읽음, 대기 일자리 수락과 거절 상태를 확인함 |
| `schedule_flow_test.dart` | 예정된 일정과 지난 근무 사이의 전환을 확인함 |
| `profile_flow_test.dart` | 프로필에서 가능한 시간을 선택하고 저장하는 흐름을 확인함 |
| `accessibility_debug_test.dart` | 접근 가능한 이름과 Android 최소 터치 영역을 확인함 |
| `responsive_layout_debug_test.dart` | 320px, 360px, 390px, 520px 화면에서 주요 탭의 overflow 발생 여부를 확인함 |
| `mock_jobs_debug_test.dart` | 일자리 목 데이터의 필수 값, 형식, 중복, 필터 조건을 확인함 |
| `employer_job_posting_flow_test.dart` | 고용주 가입부터 공고 작성·확인·등록·상세·마감·취소까지 전체 흐름과 성별·연령 필드 미노출을 확인함 |

## 3. 실행 방법

프로젝트 루트에서 아래 명령을 실행함.

전체 테스트를 실행하는 명령임.

```shell
flutter test
```

`test/debug` 아래의 디버그 테스트만 실행하는 명령임.

```shell
flutter test test/debug
```

특정 파일만 실행하는 명령임.

```shell
flutter test test/widget_test.dart
flutter test test/app/app_router_test.dart
flutter test test/core/app_foundation_test.dart
flutter test test/features/jobs/job_providers_test.dart
flutter test test/features/jobs/job_application_providers_test.dart
flutter test test/features/jobs/job_application_result_test.dart
flutter test test/features/employer/employer_job_posting_providers_test.dart
flutter test test/features/employer/job_posting_form_validation_test.dart
flutter test test/debug/app_smoke_debug_test.dart
flutter test test/debug/job_application_flow_test.dart
flutter test test/debug/voice_search_flow_test.dart
flutter test test/debug/notifications_flow_test.dart
flutter test test/debug/schedule_flow_test.dart
flutter test test/debug/profile_flow_test.dart
flutter test test/debug/accessibility_debug_test.dart
flutter test test/debug/responsive_layout_debug_test.dart
flutter test test/debug/mock_jobs_debug_test.dart
flutter test test/debug/employer_job_posting_flow_test.dart
```

테스트 이름으로 특정 테스트만 실행하는 방법임.

```shell
flutter test test/debug/app_smoke_debug_test.dart \
  --plain-name "하단 탭을 모두 이동할 수 있다"
```

로그를 더 자세히 확인하려면 `expanded` 리포터를 사용함.

```shell
flutter test test/debug --reporter expanded
```

앱 기반과 라우팅 테스트만 빠르게 확인하려면 두 디렉터리를 순서대로 실행함.

```shell
flutter test test/core
flutter test test/app
flutter test test/features/jobs
flutter test test/features/employer
```

## 4. 공통 하네스 사용 방법

### 4.1 `pumpDebugApp`

`pumpDebugApp`은 `JobUpApp`을 테스트 화면에 렌더링하고 애니메이션이 끝날 때까지 기다리는 함수임. 테스트 종료 시 화면 크기와 픽셀 비율을 자동으로 원상 복구함.

기본 화면 크기는 `390 × 844`임.

```dart
testWidgets('앱이 시작됨', (tester) async {
  await pumpDebugApp(tester);

  expect(find.text('잡업'), findsOneWidget);
});
```

특정 화면 크기를 재현하려면 `logicalSize`를 전달함.

```dart
testWidgets('320px 화면을 확인함', (tester) async {
  await pumpDebugApp(
    tester,
    logicalSize: const Size(320, 568),
  );

  expect(find.byType(Scaffold), findsOneWidget);
});
```

앱 부팅 중 build 오류나 overflow가 발생하면 `앱 부팅` 단계의 실패로 보고됨.

### 4.2 `debugStep`

`debugStep`은 탭, 스크롤, 버튼 선택 등의 사용자 동작을 하나의 진단 단계로 감싸는 함수임.

다음 작업을 순서대로 수행함.

1. `[DEBUG] 시작` 로그를 출력함
2. 전달받은 사용자 동작을 실행함
3. `pumpAndSettle()`로 화면 갱신과 애니메이션 완료를 기다림
4. Flutter 프레임 예외를 확인함
5. 예외가 없으면 `[DEBUG] 완료` 로그를 출력함

사용 예시임.

```dart
await debugStep(tester, '오늘 필터 선택', () async {
  await tester.tap(find.widgetWithText(ChoiceChip, '오늘'));
});
```

성공 시 핵심 출력 예시임.

```text
[DEBUG] 시작: 오늘 필터 선택
[DEBUG] 완료: 오늘 필터 선택
00:01 +1: All tests passed!
```

Flutter 예외 발생 시 출력 예시임.

```text
[DEBUG] 시작: 오늘 필터 선택
Expected: null
  Actual: FlutterError:<A RenderFlex overflowed by 18 pixels on the right.>
오늘 필터 선택 중 Flutter 예외 발생
00:01 +0 -1: Some tests failed.
```

`[DEBUG] 시작`은 출력되었으나 `[DEBUG] 완료`가 출력되지 않았다면 해당 단계의 동작 또는 렌더링 중 실패한 상태임.

### 4.3 `expectNoFlutterException`

`expectNoFlutterException`은 Flutter 테스트 바인딩이 수집한 마지막 예외를 꺼내어 `null`인지 검사하는 함수임.

`RenderFlex overflow`, 위젯 build 오류, 잘못된 상태 변경 등의 프레임 예외 탐지에 사용함.

```dart
await tester.tap(find.text('저장'));
await tester.pumpAndSettle();
expectNoFlutterException(tester, step: '저장 버튼 선택');
```

`tester.takeException()`은 예외를 꺼내면서 소비함. 따라서 같은 예외를 여러 번 확인하기보다 사용자 동작이 끝나는 지점마다 한 번씩 호출하는 방식이 적합함.

### 4.4 `dumpVisibleText`

`dumpVisibleText`는 현재 위젯 트리에 존재하는 모든 `Text` 위젯의 문자열을 정렬하고 중복 제거한 뒤 콘솔에 출력하는 함수임.

다음 상황에서 유용함.

- `find.text()`가 원하는 문구를 찾지 못하는 경우임
- 화면에 어떤 텍스트가 실제 렌더링되었는지 확인해야 하는 경우임
- 줄바꿈이나 띄어쓰기 차이를 확인해야 하는 경우임

`app_smoke_debug_test.dart`에 있는 아래 주석을 해제하여 사용할 수 있음.

```dart
dumpVisibleText(tester);
```

출력 예시임.

```text
[DEBUG] 화면 Text (5개)
  - Job Up
  - 광주광역시 광산구
  - 김영희님, 오늘도 / 좋은 일 찾아볼까요?
  - 내 일정
  - 잡업
```

줄바꿈 문자는 출력 시 ` / `로 바뀌므로 한 줄에서 비교할 수 있음.

### 4.5 `openBottomTab`

`openBottomTab`은 하단 내비게이션의 표시 문구를 찾아 탭하고, 화면 이동 후 Flutter 예외까지 확인하는 함수임.

```dart
await openBottomTab(tester, '알림');
expect(find.text('새 알림 2개가 있어요.'), findsOneWidget);
```

내부적으로 `debugStep`을 사용하므로 다음과 같이 시작과 완료 로그가 출력됨.

```text
[DEBUG] 시작: 알림 탭 이동
[DEBUG] 완료: 알림 탭 이동
```

존재하지 않는 탭을 전달하면 Finder 오류로 실패함.

```text
The finder "Found 0 widgets with text \"설정\"" could not find any matching widgets.
00:00 +0 -1: Some tests failed.
```

### 4.6 `scrollTo`

`scrollTo`는 첫 번째 `Scrollable` 위젯을 이동하여 대상 Finder가 화면에 보일 때까지 스크롤하는 함수임. 목록 아래쪽의 버튼이나 카드 선택 전에 사용함.

```dart
await scrollTo(tester, find.text('가능한 시간'));
await tester.tap(find.text('가능한 시간'));
```

대상을 찾지 못하면 `scrollUntilVisible()`에서 실패하므로 잘못된 문구 또는 잘못된 화면에 있는지 확인해야 함.

### 4.7 `pumpDebugAppAsEmployer`

`pumpDebugAppAsEmployer`는 고용주(구인자) 흐름 디버그 테스트 전용 부팅 도우미임. `pumpDebugApp`과 달리 카카오 로그인으로 바로 들어가지 않고, 회원가입 → 역할 선택(구인자) → 전화번호 인증 → 가입 완료까지 진행한 뒤 구인자 홈에 도달함.

```dart
testWidgets('구인자 홈에서 시작함', (tester) async {
  await pumpDebugAppAsEmployer(tester);

  expect(find.text('구인자 홈'), findsOneWidget);
});
```

인증번호 전송 후에는 `RecruiterSignUpPage`가 1초 주기 `Timer.periodic`으로 남은 시간을 갱신함. 이 구간에서 `pumpAndSettle()`을 호출하면 타이머가 계속 새 프레임을 요청해 테스트가 끝나지 않으므로, `pumpDebugAppAsEmployer` 내부에서는 인증번호 전송·확인 직후 `pump()`만 호출함(`test/widget_test.dart`의 구인자 가입 테스트와 동일한 패턴).

기존 `pumpDebugApp`은 이 도우미를 추가하면서 변경하지 않았음. 구직자 흐름 테스트는 그대로 `pumpDebugApp`을 사용함.

## 5. 앱 스모크 테스트 사용 방법

대상 파일은 `test/debug/app_smoke_debug_test.dart`임.

### 5.1 앱 시작 확인

다음 위젯과 문구가 존재하는지 확인함.

- `MaterialApp` 1개가 존재하는지 확인함
- `Scaffold` 1개가 존재하는지 확인함
- 앱 제목인 `잡업`이 존재하는지 확인함

앱의 첫 화면이 바뀌었다면 해당 테스트의 `expect()` 문구도 함께 변경해야 함.

성공 출력 예시임.

```text
00:00 +0: 앱 스모크 디버그 앱이 예외 없이 시작된다
00:00 +1: All tests passed!
```

앱 제목을 찾지 못한 경우의 실패 출력 예시임.

```text
Expected: exactly one matching candidate
  Actual: Found 0 widgets with text "잡업"
   Which: means none were found but one was expected
The test description was: 앱이 예외 없이 시작된다
00:00 +0 -1: Some tests failed.
```

### 5.2 하단 탭 이동 확인

`destinations` 맵의 key는 선택할 하단 탭 문구이며, value는 이동 완료 후 화면에서 확인할 대표 문구임.

```dart
const destinations = <String, String>{
  '내 일정': '확정된 일과 지난 근무를 한눈에 확인하세요.',
  '일자리 찾기': '3개의 일자리를 찾았어요',
  '알림': '새 알림 2개가 있어요.',
  '내 정보': '광주광역시 광산구 · 본인 확인 완료',
};
```

새 탭이 추가되면 위 맵에 `탭 이름: 이동 후 확인할 문구`를 추가함.

성공 출력 예시임.

```text
[DEBUG] 시작: 내 일정 탭 이동
[DEBUG] 완료: 내 일정 탭 이동
[DEBUG] 시작: 일자리 찾기 탭 이동
[DEBUG] 완료: 일자리 찾기 탭 이동
[DEBUG] 시작: 알림 탭 이동
[DEBUG] 완료: 알림 탭 이동
[DEBUG] 시작: 내 정보 탭 이동
[DEBUG] 완료: 내 정보 탭 이동
00:01 +1: All tests passed!
```

이동 후 대표 문구가 없을 때의 실패 출력 예시임.

```text
Expected: exactly one matching candidate
  Actual: Found 0 widgets with text "새 알림 2개가 있어요."
The test description was: 하단 탭을 모두 이동할 수 있다
00:01 +0 -1: Some tests failed.
```

### 5.3 일자리 필터 확인

홈 목록을 위로 스크롤하고 `오늘` ChoiceChip을 선택한 뒤 결과 목록을 확인함.

현재 검증 조건은 다음과 같음.

- 오늘 일자리인 `하남동 물류센터 소포 분류`가 표시되어야 함
- 오늘 일자리가 아닌 `수완동 마트 진열 보조`는 표시되지 않아야 함

다른 필터를 검사하려면 ChoiceChip 문구와 예상 일자리 문구를 변경함.

```dart
await debugStep(tester, '오전 필터 선택', () async {
  await tester.tap(find.widgetWithText(ChoiceChip, '오전'));
});

expect(find.text('수완동 마트 진열 보조'), findsOneWidget);
```

## 6. 반응형 레이아웃 테스트 사용 방법

대상 파일은 `test/debug/responsive_layout_debug_test.dart`임.

현재 검사하는 논리 화면 크기는 다음과 같음.

```dart
const screenSizes = <String, Size>{
  '초소형 화면': Size(320, 568),
  '소형 안드로이드': Size(360, 640),
  '일반 모바일': Size(390, 844),
  '앱 최대 너비': Size(520, 900),
};
```

각 화면 크기에서 앱을 새로 렌더링한 뒤 `내 일정`, `일자리 찾기`, `알림`, `내 정보` 탭을 모두 방문함. 각 탭 렌더링 직후 Flutter 예외를 검사함.

새 화면 크기를 추가하는 예시임.

```dart
const screenSizes = <String, Size>{
  '초소형 화면': Size(320, 568),
  '소형 안드로이드': Size(360, 640),
  '일반 모바일': Size(390, 844),
  '앱 최대 너비': Size(520, 900),
};
```

새 하단 탭을 추가했다면 반복문 목록에도 해당 탭을 추가함.

```dart
for (final tab in ['내 일정', '일자리 찾기', '알림', '내 정보', '설정']) {
  // 각 탭을 렌더링하고 예외를 확인함
}
```

성공 출력 예시임.

```text
[DEBUG] 시작: 소형 안드로이드 - 홈 렌더링
[DEBUG] 완료: 소형 안드로이드 - 홈 렌더링
[DEBUG] 시작: 소형 안드로이드 - 내 일정 렌더링
[DEBUG] 완료: 소형 안드로이드 - 내 일정 렌더링
[DEBUG] 시작: 소형 안드로이드 - 알림 렌더링
[DEBUG] 완료: 소형 안드로이드 - 알림 렌더링
[DEBUG] 시작: 소형 안드로이드 - 내 정보 렌더링
[DEBUG] 완료: 소형 안드로이드 - 내 정보 렌더링
00:01 +1: All tests passed!
```

가로 overflow 발생 시 출력 예시임.

```text
[DEBUG] 시작: 초소형 화면 - 내 일정 렌더링
══╡ EXCEPTION CAUGHT BY RENDERING LIBRARY ╞════════════════════
The following assertion was thrown during layout:
A RenderFlex overflowed by 24 pixels on the right.
Expected: null
  Actual: FlutterError:<A RenderFlex overflowed by 24 pixels on the right.>
reason: [초소형 화면 - 내 일정 렌더링] 중 Flutter 예외 발생
00:01 +0 -1: Some tests failed.
```

이 경우 실패 단계의 화면 크기와 탭을 기준으로 고정 너비, 과도한 padding, `Row` 내부 위젯을 우선 점검함.

## 7. 목 데이터 무결성 테스트 사용 방법

대상 파일은 `test/debug/mock_jobs_debug_test.dart`임.

위젯을 렌더링하지 않고 `jobs` 목록을 직접 검사하므로 비교적 빠르게 실행되는 단위 테스트임.

### 7.1 필수 표시 값과 형식 확인

각 일자리의 다음 값을 확인함.

- `title`, `place`, `task`, `time`이 빈 문자열이 아닌지 확인함
- `pay`가 `54,000원`과 같은 형식인지 확인함
- `distance`가 `1.8km`와 같은 형식인지 확인함

급여 형식은 다음 정규식으로 검사함.

```dart
RegExp(r'^\d{1,3}(,\d{3})*원$')
```

거리 형식은 다음 정규식으로 검사함.

```dart
RegExp(r'^\d+(\.\d+)?km$')
```

### 7.2 식별 값과 필터 조건 확인

다음 조건을 확인함.

- 일자리 제목이 서로 중복되지 않는지 확인함
- `remainingSlots`가 1 이상인지 확인함
- 모든 일자리가 `JobFilter.all`을 포함하는지 확인함
- 모든 `JobFilter.label`이 서로 다른지 확인함

성공 출력 예시임.

```text
00:00 +0: 일자리 목 데이터 무결성 필수 표시 값이 비어 있지 않다
00:00 +1: 일자리 목 데이터 무결성 식별 값과 필터 조건이 일관된다
00:00 +2: All tests passed!
```

급여 형식이 잘못된 경우의 실패 출력 예시임.

```text
Expected: match '^\d{1,3}(,\d{3})*원$'
  Actual: '54000'
   Which: does not match
reason: 하남동 물류센터 소포 분류: pay 형식
00:00 +0 -1: Some tests failed.
```

중복 제목이 존재하는 경우의 실패 출력 예시임.

```text
Expected: <3>
  Actual: <2>
reason: 일자리 제목은 중복되면 안 됩니다.
00:00 +1 -1: Some tests failed.
```

새 필드가 화면 표시에 필수라면 `필수 표시 값이 비어 있지 않다` 테스트의 반복문에 `expect()`를 추가함.

```dart
expect(job.type.trim(), isNotEmpty, reason: '${job.title}: type');
```

## 8. 핵심 사용자 흐름 테스트 사용 방법

### 8.1 일자리 신청 흐름

대상 파일은 `test/debug/job_application_flow_test.dart`임.

`test/debug/job_application_flow_test.dart`는 다음 두 기본 경로를 확인함.

- 일자리 상세 열기 → 신청 전 확인 → 신청 확정 → 성공 화면 → 홈 복귀 경로를 확인함
- 일자리 상세 열기 → 신청 전 확인 → 돌아가기 → 신청되지 않은 홈 화면 복귀 경로를 확인함

신청 확정 경로의 핵심 검증 코드는 다음과 같음.

```dart
await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
await tester.pumpAndSettle();
expect(find.text('근무가 확정됐어요!'), findsOneWidget);
```

성공 출력 예시임.

```text
[DEBUG] 시작: 일자리 상세 열기
[DEBUG] 완료: 일자리 상세 열기
[DEBUG] 시작: 신청 전 확인 화면 이동
[DEBUG] 완료: 신청 전 확인 화면 이동
[DEBUG] 시작: 일자리 신청 확정
[DEBUG] 완료: 일자리 신청 확정
[DEBUG] 시작: 신청 완료 후 홈 복귀
[DEBUG] 완료: 신청 완료 후 홈 복귀
```

신청 확정 화면이 나타나지 않는 경우의 실패 출력 예시임.

```text
Expected: exactly one matching candidate
  Actual: Found 0 widgets with text "근무가 확정됐어요!"
The test description was: 일자리 상세 확인부터 신청 확정과 홈 복귀까지 완료한다
```

추가 신청 상태 테스트 대상은 다음 두 파일임.

- `test/features/jobs/job_application_providers_test.dart`
- `test/features/jobs/job_application_result_test.dart`

Mock `JobApplicationRepository`를 Provider override로 주입하여 다음 계약을 확인함.

- 첫 번째 요청이 끝나기 전에 같은 신청을 다시 보내지 않음
- 실패한 신청을 같은 조건으로 다시 시도함
- 마감 결과의 대기 순번을 표시함
- 서버가 전달한 신청 불가 사유를 그대로 표시함
- 확정 또는 대기 신청을 사용자 확인 후 취소함
- 신청 오류 화면에서 재시도하면 정상 결과로 전환됨
- 확정 화면의 개발용 미리보기에서 대기·신청 불가·오류 결과로 전환됨

### 8.2 음성 검색 흐름

대상 파일은 `test/debug/voice_search_flow_test.dart`임.

다음 동작을 확인함.

- 음성 검색 바텀시트가 열리는지 확인함
- `눌러서 말하기`를 선택하면 `듣고 있어요…`로 바뀌는지 확인함
- 다시 선택하면 듣기 상태가 종료되는지 확인함
- 추천 문장을 선택하면 바텀시트가 닫히고 `신청 가능` ChoiceChip이 선택되는지 확인함

성공 출력 예시임.

```text
[DEBUG] 시작: 음성 검색 열기
[DEBUG] 완료: 음성 검색 열기
[DEBUG] 시작: 음성 듣기 시작
[DEBUG] 완료: 음성 듣기 시작
[DEBUG] 시작: 음성 듣기 중지
[DEBUG] 완료: 음성 듣기 중지
```

필터 상태가 변경되지 않은 경우의 실패 출력 예시임.

```text
Expected: true
  Actual: <false>
The test description was: 추천 문장을 선택하면 신청 가능 필터가 적용된다
```

### 8.3 알림 상태 변경 흐름

대상 파일은 `test/debug/notifications_flow_test.dart`임.

각 테스트는 앱을 새로 시작하므로 수락과 거절 상태가 서로 영향을 주지 않음.

다음 상태를 확인함.

- `모두 읽음` 선택 후 `새 알림이 없어요.`가 표시되는지 확인함
- 대기 일자리를 수락하면 `참여한다고 답했어요 · 근무 확정`이 표시되는지 확인함
- 대기 일자리를 거절하면 `이번 제안은 정중히 거절했어요`가 표시되는지 확인함
- 응답 후 수락과 거절 버튼이 사라지는지 확인함

성공 출력 예시임.

```text
[DEBUG] 시작: 알림 탭 이동
[DEBUG] 완료: 알림 탭 이동
[DEBUG] 시작: 대기 일자리 수락
[DEBUG] 완료: 대기 일자리 수락
```

상태 문구가 바뀌지 않는 경우의 실패 출력 예시임.

```text
Expected: exactly one matching candidate
  Actual: Found 0 widgets with text "참여한다고 답했어요 · 근무 확정"
```

### 8.4 일정 전환 흐름

대상 파일은 `test/debug/schedule_flow_test.dart`임.

`예정된 일`에서 `지난 일`로 전환하여 과거 근무와 지급 완료 정보를 확인한 뒤 다시 예정된 일정으로 복귀함.

성공 출력 예시임.

```text
[DEBUG] 시작: 지난 근무 보기
[DEBUG] 완료: 지난 근무 보기
[DEBUG] 시작: 예정된 근무로 복귀
[DEBUG] 완료: 예정된 근무로 복귀
```

SegmentedButton의 상태가 반영되지 않은 경우 `4번` 또는 과거 일자리 문구를 찾지 못하여 실패함.

### 8.5 프로필 편집 흐름

대상 파일은 `test/debug/profile_flow_test.dart`임.

다음 경로를 확인함.

```text
내 정보 → 가능한 시간 → 내 소개 카드 → 일할 수 있는 시간
→ 평일 오후 선택 → 저장하기 → 저장 안내 확인
```

선택 전후의 `FilterChip.selected` 값이 `false`에서 `true`로 변경되는지 직접 확인함.

성공 출력 예시임.

```text
[DEBUG] 시작: 평일 오후 선택
[DEBUG] 완료: 평일 오후 선택
[DEBUG] 시작: 가능한 시간 저장
[DEBUG] 완료: 가능한 시간 저장
```

저장이 완료되지 않은 경우의 실패 출력 예시임.

```text
Expected: exactly one matching candidate
  Actual: Found 0 widgets with text "가능한 시간을 저장했어요."
```

### 8.6 고용주 공고 등록·관리 흐름

대상 파일은 `test/debug/employer_job_posting_flow_test.dart`임. `pumpDebugAppAsEmployer`로 구인자 홈까지 부팅한 뒤 다음을 확인함.

- 공고 등록 화면에 성별·연령 조건 입력란이 없는지 확인함
- 필수값을 비운 채 제출하면 항목별 오류 문구가 표시되는지 확인함
- 근무 시작·종료 일시를 각각 날짜+시간으로 선택할 수 있는지 확인함
- 종료 날짜를 따로 바꾸지 않으면 시작 날짜가 기본값으로 쓰여, 등록 전 확인 화면의 "일시" 표시가 날짜를 반복하지 않고 시간만 이어지는지 확인함
- 등록 → 목록 반영 → 상세 진입 → 확정자 명단 표시(또는 빈 상태 문구) 흐름을 확인함
- 마감·취소가 확인 다이얼로그를 거쳐 반영되고, 다이얼로그를 취소하면 상태가 그대로 유지되는지 확인함
- 처리된 공고는 마감·취소 버튼이 사라지고 상태 안내 문구로 바뀌는지 확인함
- 핵심 버튼들이 Android 최소 터치 영역을 충족하는지 확인함

핵심 검증 코드는 다음과 같음.

```dart
final workTimeRow = tester
    .widgetList<InfoRow>(find.byType(InfoRow))
    .firstWhere((row) => row.label == '일시');
expect('년'.allMatches(workTimeRow.value).length, 1);
```

성공 출력 예시임.

```text
[DEBUG] 시작: 공고 등록 화면 열기
[DEBUG] 완료: 공고 등록 화면 열기
[DEBUG] 시작: 빈 폼 제출 시 검증 오류 표시
[DEBUG] 완료: 빈 폼 제출 시 검증 오류 표시
[DEBUG] 시작: 근무 시작 일시 선택
[DEBUG] 완료: 근무 시작 일시 선택
[DEBUG] 시작: 근무 종료 일시 선택
[DEBUG] 완료: 근무 종료 일시 선택
[DEBUG] 시작: 공고 등록 확정
[DEBUG] 완료: 공고 등록 확정
```

날짜 선택 다이얼로그의 확인 버튼을 찾지 못하는 경우의 실패 출력 예시임(영문 로케일 기준 `OK` 버튼).

```text
Expected: exactly one matching candidate
  Actual: Found 0 widgets with text "OK"
```

이 경우 `showDatePicker`/`showTimePicker` 호출 순서가 바뀌었는지, 또는 필드를 열기 전 화면 위치가 스크롤되어 있지 않은지 확인함.

## 9. 중앙 라우팅 테스트 사용 방법

대상 파일은 `test/app/app_router_test.dart`임.

다음 동작을 확인함.

- `AppRoutes.profileResume` 경로가 소개 카드 화면을 표시함
- 등록되지 않은 경로가 오류로 종료되지 않고 홈 복구 화면을 표시함

라우팅 테스트는 `NavigationBar`가 포함된 앱 문맥에서 `Navigator.pushNamed()`를 호출함. 경로 이름을 직접 문자열로 반복하지 않고 앱 코드와 같은 `AppRoutes` 상수를 사용함.

```dart
final context = tester.element(find.byType(NavigationBar));
Navigator.of(context).pushNamed(AppRoutes.profileResume);
await tester.pumpAndSettle();

expect(find.text('내 소개 카드'), findsOneWidget);
```

경로를 추가하거나 이름을 변경할 때는 정상 화면과 잘못된 인자 처리 여부를 함께 검증해야 함.

## 10. 앱 기반 계약 테스트 사용 방법

대상 파일은 `test/core/app_foundation_test.dart`임.

현재 다음 계약을 실제 네트워크 연결 없이 검증함.

- `AppConfig`에 API 기본 주소를 명시적으로 주입할 수 있음
- `ApiResponse`가 2xx 응답만 성공으로 판별함
- `MemoryAuthTokenStorage`가 액세스 토큰을 저장하고 제거함
- `MockJobRepository`가 `JobFilter` 조건에 맞는 공고만 반환함

대상 파일 `test/features/jobs/job_providers_test.dart`는 Riverpod 컨테이너에 Repository를 override하여 다음 상태 흐름을 추가로 검증함.

- 필터가 변경되면 공고 목록 Provider가 Repository를 다시 호출함
- Repository 예외가 `AsyncValue`의 오류 상태로 노출됨

대상 파일 `test/features/jobs/job_application_providers_test.dart`와 `job_application_result_test.dart`는 신청 Repository를 override하여 다음 상태 흐름을 검증함.

- `JobApplicationOutcome`의 확정·대기·신청 불가·취소 결과가 해당 화면으로 변환됨
- 신청 중 추가 입력이 Repository의 중복 호출로 이어지지 않음
- 신청 오류 후 마지막 요청을 재시도할 수 있음

대상 파일 `test/features/employer/employer_job_posting_providers_test.dart`도 같은 `ProviderContainer.overrideWithValue` 방식을 사용해 다음을 확인함.

- 공고 작성이 목록 맨 앞에 반영됨
- 마감·취소가 대상 공고의 상태만 바꾸고 다른 공고에는 영향이 없음
- 이미 마감·취소된 공고를 다시 요청하면 상태가 바뀌지 않음(Repository의 멱등 처리)

동시 중복 마감 요청 가드는 타이밍에 좌우되는 문제라, 실제 지연 대신 `Completer`로 Repository 응답을 직접 붙잡아 두는 fake Repository를 사용해 결정적으로 검증함.

```dart
final first = notifier.closeJobPosting(targetId);
final second = notifier.closeJobPosting(targetId);
expect(repository.closeCallCount, 1); // 두 번째 호출은 첫 호출이 끝나기 전에 가드됨

repository.releasePendingClose();
await Future.wait([first, second]);
```

컨트롤러가 `employerPendingActionIdsProvider`에 id를 추가하는 시점이 Repository 호출 전 동기 구간이라, `first` 호출이 첫 `await` 지점에서 멈춰 있는 동안 `second` 호출은 Repository에 도달하지 않고 즉시 반환됨. 이 순서는 실제 `await` 없이도 보장되므로 테스트에 별도 지연이나 재시도가 필요 없음.

`MemoryAuthTokenStorage` 테스트는 개발용 구현의 동작만 보장함. 실제 로그인에서 보안 저장소 구현을 추가하면 저장·조회·삭제와 앱 재실행 후 복원 여부를 해당 구현의 별도 테스트로 검증해야 함.

현재 `HttpApiClient`의 실제 요청 직렬화와 오류 변환은 테스트하지 않음. 공고 API 연동 시 가짜 HTTP 서버 또는 주입 가능한 전송 계층을 사용하여 다음 경우를 추가함.

- 정상 JSON 응답과 빈 응답
- Bearer 토큰 헤더 전달
- 쿼리 매개변수와 요청 본문 직렬화
- 4xx·5xx 오류 응답
- 연결 실패와 요청 시간 초과

## 11. 접근성 테스트 사용 방법

대상 파일은 `test/debug/accessibility_debug_test.dart`임.

`ensureSemantics()`로 접근성 트리를 활성화하고 다음 조건을 확인함.

- 내 일정, 일자리 찾기, 알림, 내 정보에 스크린 리더가 읽을 수 있는 이름이 존재하는지 확인함
- 음성 검색 작업에 접근 가능한 이름이 존재하는지 확인함
- 핵심 화면의 터치 대상이 Android 최소 크기 지침을 충족하는지 확인함

성공 출력 예시임.

```text
00:00 +0: 핵심 내비게이션과 작업 버튼에 접근 가능한 이름이 있다
00:00 +1: 핵심 화면의 터치 대상이 Android 최소 크기를 충족한다
00:00 +2: All tests passed!
```

접근 가능한 이름이 없는 경우의 실패 출력 예시임.

```text
Expected: at least one matching candidate
  Actual: Found 0 widgets with a semantics label matching "알림"
reason: 알림 내비게이션의 접근성 이름이 필요합니다.
```

터치 대상이 너무 작은 경우 어느 위젯이 지침을 위반했는지 사각형 좌표와 함께 출력됨. 해당 버튼의 `minimumSize`, padding 또는 `visualDensity`를 우선 확인함.

## 12. 테스트 작성 시 권장 패턴

하나의 테스트는 하나의 사용자 흐름만 검사하는 구성이 적합함.

```dart
testWidgets('사용자가 알림을 모두 읽음 처리함', (tester) async {
  await pumpDebugApp(tester);

  await debugStep(tester, '알림 탭 이동', () async {
    await tester.tap(find.text('알림').last);
  });

  await debugStep(tester, '모두 읽음 선택', () async {
    await tester.tap(find.text('모두 읽음'));
  });

  expect(find.text('새 알림이 없어요.'), findsOneWidget);
});
```

목록 아래쪽의 위젯을 선택해야 한다면 먼저 `scrollUntilVisible()`을 사용하는 방식이 안정적임.

```dart
await tester.scrollUntilVisible(
  find.text('오늘'),
  300,
  scrollable: find.byType(Scrollable).first,
);
```

텍스트가 여러 위치에 존재할 수 있다면 `.first`, `.last` 또는 부모 위젯 조건을 함께 사용함.

```dart
await tester.tap(find.text('내 정보').last);
await tester.tap(find.widgetWithText(NavigationDestination, '내 일정'));
```

화면 애니메이션이 있는 동작 뒤에는 `pumpAndSettle()`을 호출함. `debugStep`을 사용하면 내부에서 자동 호출함.

## 13. 실패 결과 해석 방법

대표적인 실패 메시지와 확인할 대상은 다음과 같음.

| 메시지 | 의미 | 우선 확인 대상 |
| --- | --- | --- |
| `Found 0 widgets` | Finder 조건과 일치하는 위젯이 없음 | 표시 문구 변경, 화면 이동 실패, 스크롤 여부를 확인함 |
| `Found 2 widgets` | 하나를 예상했으나 같은 위젯이 여러 개 존재함 | `.first`, `.last`, `find.descendant()` 사용을 검토함 |
| `A RenderFlex overflowed` | 화면 너비나 높이를 벗어난 레이아웃이 존재함 | `Row`, 고정 너비, padding, 긴 텍스트를 확인함 |
| `pumpAndSettle timed out` | 애니메이션이나 타이머가 계속 실행 중임 | 무한 애니메이션, 반복 타이머, 로딩 상태를 확인함 |
| `Bad state` 또는 `setState() called after dispose()` | 위젯 생명주기 이후 상태를 변경함 | 비동기 callback과 `mounted` 검사를 확인함 |
| 목 데이터 정규식 실패 | 화면 표시용 데이터 형식이 약속과 다름 | 데이터 생성 위치와 포맷터를 확인함 |

테스트가 실패하면 다음 순서로 확인함.

1. 마지막 `[DEBUG] 시작` 로그를 찾아 실패한 사용자 동작을 확인함
2. `Found 0 widgets`, overflow 등 첫 번째 핵심 오류를 확인함
3. 필요하면 `dumpVisibleText(tester)`를 호출하여 실제 화면 문구를 확인함
4. 실패 테스트만 `--plain-name`으로 다시 실행함
5. 수정 후 `flutter test test/debug`으로 디버그 테스트 전체를 재확인함

## 14. 현재 정상 실행 예시

현재 프로젝트에서 전체 테스트 실행 시 성공하는 출력 예시임.

```text
00:00 +0: loading test/debug/app_smoke_debug_test.dart
[DEBUG] 시작: 내 일정 탭 이동
[DEBUG] 완료: 내 일정 탭 이동
[DEBUG] 시작: 일자리 찾기 탭 이동
[DEBUG] 완료: 일자리 찾기 탭 이동
[DEBUG] 시작: 알림 탭 이동
[DEBUG] 완료: 알림 탭 이동
[DEBUG] 시작: 내 정보 탭 이동
[DEBUG] 완료: 내 정보 탭 이동
00:12 +72: All tests passed!
```

`+72`는 실행된 전체 테스트 수를 의미함. 테스트가 추가되거나 삭제되면 숫자가 달라지는 것이 정상임.
