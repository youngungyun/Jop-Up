# 잡업 Flutter 프로토타입

중장년 사용자가 동네 일자리를 탐색하고 신청한 뒤 일정·알림·프로필을 관리하는 흐름을 검증하기 위한 **Android 전용 Flutter UI 프로토타입**임.

기능마다 서버 연동 정도가 다름. 아래 표가 현재 상태임.

| 기능 | Repository | 상태 |
| --- | --- | --- |
| 인증 (카카오·네이버 로그인, 회원가입) | `HttpAuthRepository` | **서버 연동됨.** 실제 OAuth SDK와 백엔드 JWT 사용 |
| 공고 목록 | `HttpJobRepository` | **서버 연동됨.** 시군구 코드 기준 조회 |
| 공고 등록·관리 (구인자) | `HttpJobPostingRepository` | **서버 연동됨** |
| 주소 검색 | `HttpAddressRepository` | **서버 연동됨** |
| 공고 신청·대기열 | Mock | 미연동 |
| 일정, 알림, 정산, 출퇴근, 설문, 프로필 | Mock 또는 화면 메모리 | 미연동 |

Mock으로 동작하는 기능은 앱을 다시 실행하면 변경 내용이 초기화됨. 음성 인식, 푸시 알림, 실제 결제는 구현되어 있지 않음.

인증 토큰은 `SecureAuthTokenStorage`(`flutter_secure_storage`)에 저장함. Mock 인증 모드에서는 `MemoryAuthTokenStorage`로 대체됨.

## 현재 구현 범위

- 공고 목록 전용 홈 화면 (필터칩 + 카드 목록)
- 오늘·오전·신청 가능 일자리 필터
- 목록 위에 떠 있는 음성 검색 버튼 (드래그로 위치 이동)
- 일자리 상세와 신청 전 확인
- 신청 결과의 확정·대기 순번·신청 불가 분기
- 신청 취소 확인, 오류 재시도, 중복 요청 방지
- 개발 빌드에서 신청 결과 분기를 전환하는 QA 미리보기
- 예정된 일정과 지난 일정 전환
- 알림 읽음 처리와 대기 일자리 수락·거절
- 프로필, 신뢰도, 정산 요약
- 소개 카드와 가능한 시간 선택
- 이름 기반 중앙 라우팅과 잘못된 경로 복구 화면
- 환경별 API 주소 설정과 JSON HTTP 클라이언트
- 인증 토큰 저장소 및 공고 Repository 교체 경계
- Riverpod 기반 의존성 주입과 공유·비동기 상태 관리 구조
- 잡업 로그인 화면과 카카오·네이버 OAuth 로그인·회원가입 선택
- 최초 회원가입의 구직자·구인자 역할 선택과 역할별 정보 입력
- 회원가입 필수값·입력 형식 검증과 항목별 오류 테두리·안내 문구
- 세션 복원과 역할별 시작 화면 분리
- 로그인 화면에서 구직자·구인자 역할을 먼저 선택한 뒤 로그인하는 기능
- 구인자 홈 화면과 "내 공고" 목록(로딩·빈 상태·오류·재시도)
- 공고 작성 폼(근무 시작·종료 일시, 장소, 급여, 정원, 선택 자격 조건·신뢰 점수 하한)과 등록 전 확인 화면
- 공고 상세, 확정자 명단 표시, 마감·취소(확인 다이얼로그와 처리 중 중복 요청 방지)
- QR 출퇴근 인증 화면과 구인자 QR 표시
- 정산 내역, 퇴근 후 근로자 설문
- 잡업 로고 기반 앱 아이콘·스플래시와 세션 확인 중 로고 화면

## 실행 방법

### 준비 사항

- Flutter SDK 및 Android Studio 설치
- Android SDK 설치
- Android 에뮬레이터 또는 USB 디버깅이 켜진 Android 기기 준비
- `flutter doctor -v`에서 Android 관련 필수 항목 확인

### 실행

프로젝트 루트에서 명령을 순서대로 실행함.

```powershell
flutter pub get
flutter devices
flutter run
```

카카오·네이버 키 없이 로컬 백엔드 API를 확인하려면 Mock 인증 모드로 실행함. 로그인 버튼을 누르면 OAuth 없이 회원 ID 1로 진입하고, 공고와 관심 지역은 실제 API를 사용함. 릴리스 빌드에서는 이 값이 무시됨.

```powershell
flutter run --dart-define=USE_MOCK_AUTH=true
```

백엔드 없이 화면만 확인할 때는 공고와 관심 지역 목업도 명시적으로 켬.

```powershell
flutter run --dart-define=USE_MOCK_AUTH=true --dart-define=USE_MOCK_INTEREST_FEED=true --dart-define=USE_MOCK_INTEREST_DISTRICTS=true
```

API 기본 주소는 Android 에뮬레이터에서 로컬 Spring 서버에 접근할 수 있는 `http://10.0.2.2:8080`임. 다른 개발 서버를 사용할 때는 빌드 환경값으로 주입함.

```powershell
flutter run --dart-define=API_BASE_URL=https://api.example.com
```

운영 환경에서는 요구사항 NF8에 따라 HTTPS 주소를 사용해야 함.

기기가 여러 대라면 Android 기기 ID를 지정함.

```powershell
flutter run -d <ANDROID_DEVICE_ID>
```

이 프로젝트는 Android 플랫폼만 유지함. `ios`, `web`, `windows`, `linux`, `macos` 플랫폼 폴더는 포함하지 않음.

## 화면 흐름

```text
JobUpApp
└─ AuthGate
   ├─ 로그인 화면
   │  ├─ 구직자·구인자 역할 선택
   │  ├─ 카카오로 로그인
   │  ├─ 네이버로 로그인
   │  └─ 회원가입
   └─ OAuth 회원가입 → 최초 역할 선택
      ├─ 구직자 → 구직자 정보 입력 → AppFrame
      │  ├─ 내 일정
      │  ├─ 일자리 찾기
      │  ├─ 알림
      │  └─ 내 정보
      └─ 구인자 → 구인자 정보 입력 → 구인자 홈(EmployerHomePage)
         ├─ 내 공고 목록
         ├─ 공고 등록 폼 → 등록 전 확인 → 등록 완료
         └─ 공고 상세 → 확정자 명단 · 마감 · 취소
```

`AuthGate`는 로그인 세션 상태를 구독하여 로그아웃 상태에는 잡업 OAuth 로그인 화면을 표시함. 기존 사용자는 로그인 화면에서 구직자·구인자 역할을 먼저 선택한 뒤 카카오·네이버 로그인으로 진입함. 신규 사용자는 회원가입 화면에서 OAuth 계정을 선택한 뒤 최초 1회 역할을 정함. 구직자는 이름, 구인자는 성명과 선택 사업자 정보를 입력한 뒤 역할별 시작 화면으로 이동함. 별도 잡업 계정·비밀번호는 제공하지 않음.

소셜 SDK가 받아온 토큰을 백엔드에 넘기면 백엔드가 자체 JWT(access·refresh)를 발급하고, 앱은 이를 보안 저장소에 보관함. 앱을 다시 켜면 `AuthSessionController.build()`가 저장된 토큰으로 세션을 복원하며, 그동안 `AuthStage.loading` 화면(잡업 로고)이 표시됨. 아직 가입하지 않은 계정은 백엔드가 signup 토큰을 돌려주고 역할·정보 입력 단계로 이어짐.

구인자 시작 화면(`EmployerHomePage`)은 등록한 공고 목록을 보여주고, 공고 작성·등록 전 확인·상세·마감·취소까지 기능 내부에서 자체적으로 화면을 전환함. 중앙 라우팅(`AppRouter`)에는 아직 등록하지 않았으며, 이유는 "중앙 라우팅" 절에서 설명함.

하단 내비게이션은 `AppFrame`에서 관리하며 탭 순서는 `AppTab` 열거형(`내 일정` · `일자리 찾기` · `알림` · `내 정보`)과 일치함. 앱을 열면 이미 잡힌 근무를 먼저 보도록 `내 일정` 탭이 기본으로 선택됨. 탭 화면은 `IndexedStack`으로 유지하여 공고 필터, 알림 응답과 같은 화면 상태가 탭 이동만으로 초기화되지 않도록 함.

짧고 현재 문맥을 유지해야 하는 음성 검색과 일자리 상세는 바텀시트로 표시함. 신청 확인·결과와 프로필 편집처럼 독립적인 작업은 `AppRouter`에 등록한 이름 기반 경로를 이용해 전체 화면으로 표시함. 신청 결과 화면은 Repository가 반환한 확정·대기·신청 불가·취소 결과를 표시하며 화면이 종료되면 임시 신청 상태를 정리함. 등록되지 않은 경로는 사용자가 홈으로 복구할 수 있는 안내 화면을 표시함.

## 프로젝트 구조

```text
lib/
├─ main.dart
└─ src/
   ├─ app/          job_up_app · app_frame · app_router · app_providers · app_tab_controller
   ├─ core/         config/app_config · network/api_client · theme/app_theme
   ├─ features/
   │  ├─ address/       주소 검색
   │  ├─ attendance/    QR 출퇴근 인증, 구인자 QR 표시
   │  ├─ auth/          로그인·회원가입, 세션, 토큰 저장소
   │  ├─ employer/      구인자 공고 등록·관리
   │  ├─ jobs/          공고 목록(홈), 상세·신청 흐름
   │  ├─ notifications/ 알림, 대기 제안 수락·거절
   │  ├─ profile/       프로필, 이력, 자격증, 가능 시간
   │  ├─ schedule/      내 일정, 대기중인 일
   │  ├─ settlement/    정산 내역
   │  └─ survey/        퇴근 후 근로자 설문
   └─ shared/       widgets/common_widgets

assets/images/   jobup_logo(전체 락업) · jobup_mark(마크만, 런처 아이콘 원본)
android/app/src/main/res/   런처 아이콘 · 스플래시 리소스
```

기능 폴더는 대체로 `data/`(Repository 인터페이스와 구현) · `models/` · `providers/` · `widgets/`와 화면 파일로 구성함. 다만 모든 기능이 네 폴더를 다 갖지는 않음 — 서버 연동이 없는 `notifications`, `schedule`은 아직 화면 파일 하나로만 되어 있음 ("현재 구조 평가" 2번 참고).

### 디렉터리 책임

| 경로 | 책임 |
| --- | --- |
| `main.dart` | 앱 실행과 `JobUpApp` 공개 export만 담당함. |
| `src/app` | `MaterialApp`, 의존성 조립, 중앙 라우팅, 앱 바, 탭, 하단 내비게이션 등 앱 전체 골격을 담당함. |
| `src/core` | 환경 설정, 네트워크, 색상과 테마처럼 앱 전체에서 사용하는 기반 값을 담당함. |
| `src/features` | 일자리, 일정, 알림, 프로필처럼 사용자 기능별 코드를 담당함. |
| `src/shared` | 실제로 두 기능 이상에서 사용하는 UI와 도우미를 담당함. |

각 파일은 필요한 의존성을 직접 import함. Dart `part`를 사용하지 않아 파일 간 의존성이 코드에 명시적으로 드러남.

## 주요 설계 결정

### 기능 중심 구조

화면 종류별로 모든 페이지를 한 폴더에 모으는 대신 일자리·일정·알림·프로필 기능을 기준으로 코드를 배치함. 기능을 수정할 때 관련 화면과 모델을 가까운 위치에서 찾고, 서로 다른 팀원이 기능 단위로 작업할 때 충돌을 줄이기 위함임.

### Riverpod 상태 범위

상태 관리와 의존성 주입에는 `flutter_riverpod`을 사용함. 앱 루트의 `ProviderScope`가 Provider 생명주기를 관리하고 테스트에서는 override로 Mock과 오류 구현을 교체함.

- `Provider`: API 설정, API Client, 토큰 저장소, 기능별 Repository
- `Notifier`: 현재 앱 탭과 공고 필터처럼 동기적으로 공유되는 상태
- `AsyncNotifier`: 공고 목록과 신청처럼 로딩·데이터·오류·재시도가 필요한 서버 상태
- `setState`: 한 화면 안에서 끝나는 입력, 임시 선택, 애니메이션 상태

화면은 API Client를 직접 호출하지 않고 Provider를 구독함. 사용자 행동은 Notifier의 메서드로 전달하고, Repository가 Mock인지 실제 API 구현인지는 화면이 알지 않도록 함.

### 문자열 대신 의미 있는 타입 사용

- `AppTab`: 현재 탭을 숫자 대신 의미 있는 값으로 표현함.
- `JobFilter`: 필터 문자열 오타와 불가능한 값을 방지함.
- `JobApplicationOutcome`: 서버의 확정·대기·신청 불가·취소 결과를 화면 상태와 분리해 표현함.
- `ScheduleView`: `true`, `false` 대신 예정·지난 일정의 의미를 드러냄.
- `WaitlistResponse`: 알림 응답 문자열이 상태 역할까지 맡지 않도록 함.
- `remainingSlots`: 남은 자리를 문자열이 아닌 정수로 보관함.

### 모델과 목업 데이터 분리

`Job` 모델과 `mock_jobs.dart`를 홈 UI에서 분리함. `JobRepository`·`JobApplicationRepository` 인터페이스와 각각의 Mock 구현을 두어 실제 API 구현을 붙일 때 화면과 상태 코드의 계약을 유지할 수 있게 함. 홈 화면은 `JobRepository`로 목록을 조회하고, 신청 화면은 `JobApplicationRepository`가 반환한 결과를 표시함. 신청 가능 여부, 대기 순번, 취소 불이익을 프론트에서 계산하지 않음.

### 중앙 라우팅

`AppRouter`가 전체 화면 경로를 한곳에서 관리함. 홈 경로는 `AuthGate`로 연결되어 로그인 세션에 따라 로그인 화면 또는 앱 프레임을 표시함. 소개 카드, 가능한 시간, 신청 확인·결과 화면은 이름 기반 경로로 관리하며, 화면은 경로 문자열을 직접 만들지 않고 `AppRoutes` 상수를 사용함.

`authSessionProvider`는 로그인·회원가입 단계, OAuth 제공자와 선택 역할을 관리하는 `Notifier`임. 기존 사용자 로그인과 신규 사용자 OAuth 가입 흐름을 분리하며, 신규 사용자는 역할별 필수 정보 입력을 완료해야 앱에 진입함. 실제 OAuth 연동 시에는 인증 콜백의 제공자 사용자 식별자로 가입 상태를 조회하고, 인증 Repository 및 보안 토큰 저장소 결과에 Provider를 연결함.

`features/employer`는 `app_router.dart`(성준 소유)를 수정하지 않음. `AppRoutes`에는 아직 이름 기반 공고 경로가 없고, 대신 `AuthGate`가 `session.role`에 따라 `AppFrame` 또는 `EmployerHomePage`를 직접 스위칭함. 공고 목록 → 작성 → 확인 → 상세로 이어지는 화면 전환은 `EmployerHomePage`부터 `Navigator.push(MaterialPageRoute(...))`로 기능 내부에서만 처리함. 알림 기능에서 특정 공고로 딥링크가 필요해지면 그때 `AppRoutes.employer*` 이름 기반 경로 추가를 라우팅 담당자에게 별도로 요청하는 것으로 남겨둠.

### 앱 의존성과 API 경계

`app_providers.dart`가 환경 설정, `ApiClient`, `AuthTokenStorage`를 Provider로 조립함. `ProviderScope`가 생명주기를 관리하며 `HttpApiClient`가 폐기될 때 내부 HTTP 자원도 정리함. 화면이나 Repository가 구체 HTTP 구현을 직접 생성하지 않으므로 Mock과 실제 구현을 교체할 수 있음.

공고 기능의 `job_providers.dart`는 Repository, 필터 상태, 비동기 공고 목록 상태를 기능 경계 안에서 관리함. 필터가 변경되면 `AsyncNotifier`가 Repository를 다시 조회하고 화면은 `AsyncValue`를 통해 로딩, 빈 상태, 오류, 재시도를 표시함.

`job_application_providers.dart`는 신청 Repository와 신청 요청 상태를 관리함. 신청 중에는 추가 요청을 무시하고, 실패 시 같은 요청을 재시도하며, 신청 화면을 벗어나면 `autoDispose`로 임시 상태를 정리함. Mock과 실제 API 구현은 Provider override 또는 Repository 구현 교체로 전환함.

구인자 공고 기능의 `employer_job_posting_providers.dart`는 같은 구조(`Provider<Repository>` → `AsyncNotifierProvider`)를 그대로 따르되, 마감·취소 처리 중인 공고 id 집합을 `employerPendingActionIdsProvider`라는 별도 `Notifier`로 분리함. 이 값을 공고 목록 상태에 얹지 않은 이유는, Dart 컬렉션이 참조 동일성으로 비교되어 같은 리스트 인스턴스를 재대입하면 구독 화면이 다시 그려지지 않기 때문임. 별도 Provider로 두면 매 처리마다 새 `Set`을 만들어 화면이 항상 즉시 반영되고, 컨트롤러도 Repository를 호출하기 전에 이 집합을 먼저 확인해 같은 공고에 대한 중복 마감·취소 요청을 Repository에 도달하기 전에 걸러냄.

### 근무 시작·종료 일시 모델

`JobPosting`과 `JobPostingDraft`는 근무 일시를 `workStartAt`/`workEndAt` 두 개의 `DateTime`으로 나누어 보관함. 공고 작성 폼에서 종료 일시를 선택할 때는 `showDatePicker`의 기본 선택값을 근무 시작 날짜로 맞추고, `firstDate`를 시작 날짜로 제한해 종료 날짜가 시작보다 앞설 수 없게 함. 대부분인 "당일 근무" 입력은 날짜 화면에서 확인만 누르면 되고, 여러 날에 걸친 근무는 날짜를 직접 바꿔서 입력할 수 있음. 검증은 `종료.isAfter(시작)` 하나로 단순화함. 화면 표시(`workTimeRangeLabel`)는 시작·종료 날짜가 같으면 종료 쪽에 날짜를 반복하지 않고 시간만 표시함.

`HttpApiClient`는 다음 공통 처리를 담당함.

- JSON 요청·응답 처리
- Bearer 액세스 토큰 헤더 추가
- 요청 시간 초과와 연결 오류 변환
- 2xx 이외 응답을 `ApiException`으로 변환
- 쿼리 매개변수와 환경별 기본 주소 결합

인증 토큰 저장소는 두 구현을 둠. 실제 실행에서는 `SecureAuthTokenStorage`(`flutter_secure_storage`)를 쓰고, Mock 인증 모드와 테스트에서는 `MemoryAuthTokenStorage`를 씀. `main.dart`가 `AppConfig.useMockAuth`에 따라 Provider override로 교체함. 일반 로컬 설정 저장소에 토큰을 평문으로 저장하지 않음.

### 과도한 파일 분리 방지

재사용되는 `JobCard`, `ProfileModule`, `ResumeModule`은 독립 파일로 분리함. 반면 홈에서만 쓰이는 `_DraggableVoiceButton`, `_EmptyJobs`, `_JobsError`는 `home_page.dart`에 비공개 위젯으로 유지함.

작은 위젯까지 무조건 별도 파일로 만드는 대신 다음 조건 중 하나를 만족할 때 분리하는 것을 원칙으로 함.

- 두 곳 이상에서 재사용됨.
- 별도 상태 또는 독립적인 동작을 가짐.
- 부모 화면의 핵심 흐름을 읽기 어렵게 할 정도로 길어짐.
- 독립적인 위젯 테스트 대상임.

## 현재 구조 평가

프로토타입 기준으로는 기능 중심 구조, 명시적인 import, Riverpod 기반 의존성 경계, 제한된 로컬 `setState()` 사용이 적절함. `main.dart` 단일 파일보다 팀 작업과 기능 탐색이 쉽고, 이후 실제 서버 상태를 기능 단위로 확장할 수 있음.

운영 서비스로 확장하기에는 다음 경계가 아직 부족함.

### 1. `common_widgets.dart`의 책임이 넓음

현재 공통 위젯 파일에는 진짜 공통 UI와 기능 전용 UI가 함께 있음.

| 현재 위젯 | 권장 위치 |
| --- | --- |
| `SectionTitle`, `StatusChip`, `InfoRow` | `shared/widgets` 유지 |
| `SimpleSchedule` | `features/schedule/widgets`로 이동 |
| `NotificationTile` | `features/notifications/widgets`로 이동 |
| `Metric` | `features/profile/widgets`로 이동 |
| `showAppSnackBar()` | `shared` 또는 `core` 유지 |

공유 폴더에는 “나중에 재사용할 수도 있는 코드”가 아니라 실제로 여러 기능에서 사용하는 코드만 배치해야 함.

### 2. 기능별 구조가 완전히 일관되지는 않음

일자리 기능에는 `data`, `models`, `widgets`가 있지만 일정·알림·프로필 데이터는 아직 화면 파일에 직접 들어 있음. API 연결 전까지는 허용 가능한 단순화이지만, 기능이 커지면 각 기능도 동일한 규칙으로 확장해야 함. `features/employer`는 처음부터 `jobs`와 같은 `data`/`models`/`providers`/`widgets` 구조로 작성해, 새 기능이 커질 때 따라야 할 기준으로 삼을 수 있음.

### 3. `job_application_flow.dart`가 여러 책임을 가짐

현재 파일 하나가 음성 검색, 일자리 상세, 신청 확인, 신청 결과를 모두 담당함. 모두 일자리 신청 흐름이라는 공통점은 있지만 변경 주기와 테스트 대상은 서로 다름.

기능이 확정되면 다음과 같이 분리하는 것이 적절함.

```text
features/jobs/
├─ sheets/
│  ├─ voice_search_sheet.dart
│  └─ job_detail_sheet.dart
└─ pages/
   ├─ application_confirmation_page.dart
   └─ job_application_page.dart
```

### 4. 역할 기반 라우팅은 아직 없음

로그인 여부와 역할에 따른 시작 화면 분리는 구현했고, 역할은 백엔드 access token의 claim에서 읽음. 다만 **경로별 역할 가드는 아직 없음** — `AppRouter`에 등록된 경로는 세션 역할을 확인하지 않으므로, 구인자 세션에서 구직자 전용 경로를 직접 호출하면 그대로 열림. 딥링크나 알림 진입이 붙기 전에 가드를 추가해야 함.

### 5. 테마 토큰이 표현 중심임

`blue`, `paper`, `muted`는 현재 색상을 바로 이해하기 쉽지만 색상 변경 시 용도가 불명확함. 디자인 시스템이 확정되면 `primary`, `surface`, `textPrimary`, `textSecondary`처럼 의미 중심 토큰으로 변경하는 것이 좋음.

### 6. 접근성과 반응형 검증이 부족함

주 사용자가 중장년층인 만큼 다음 항목을 일반 화면 테스트보다 우선해서 검증할 필요가 있음.

- 시스템 글자 크기를 키웠을 때 오버플로가 발생하지 않는지 확인
- 버튼과 칩의 최소 터치 영역 확인
- 스크린 리더용 `Semantics` 제공
- 색상 대비 확인
- 좁은 Android 기기에서 달력과 가로 배치가 잘리지 않는지 확인

## 다음 리팩터링 우선순위

### API 연결 전

1. 기능 전용 위젯을 `common_widgets.dart`에서 각 기능으로 이동
2. `job_application_flow.dart`를 시트와 페이지 단위로 분리
3. 작은 화면과 큰 글자 크기에 대한 위젯 테스트 추가
4. 남은 프로필 편집 흐름 테스트 추가
5. 색상 토큰을 의미 중심 이름으로 정리

### API 연결 (진행 중)

인증·공고 목록·구인자 공고·주소 검색은 연결을 마쳤음. 남은 항목은 다음과 같음.

1. 공고 신청·대기열 Repository를 백엔드 API에 연결
2. 일정·알림·정산·출퇴근·설문·프로필의 Mock Repository를 실제 구현으로 교체
3. 연결한 기능마다 로딩·빈 화면·네트워크 오류·재시도 상태 정의
4. 연결한 기능의 `AsyncNotifier`에 중복 요청 방지와 새로고침 정책 추가
5. 화면이 목업 데이터를 직접 참조하는 부분 제거
6. 경로별 역할 가드 추가 ("현재 구조 평가" 4번 참고)

화면 파일을 더 많이 만드는 것 자체가 목표는 아님. 기능 코드와 공유 코드의 소유권을 명확히 하고, 변경 이유가 같은 코드끼리 배치하는 것이 목표임.

## 테스트와 검증

현재 위젯 테스트는 다음 동작을 확인함.

- 로그아웃 상태의 로그인 화면 표시
- 기존 사용자의 OAuth 로그인과 로그아웃
- OAuth 회원가입 후 구직자·구인자 역할 선택
- 구직자·구인자 필수값과 사업자등록번호 형식 검증
- 잘못된 회원가입 항목의 빨간 테두리와 항목별 오류 문구 표시
- 세션 확인 중 잡업 로고 화면 표시와 로고 자산의 번들 포함 여부
- 대기 제안 수락 시 알림 카드 색 전환
- 하단 내비게이션을 통한 일정 탭 이동
- 오늘 필터 선택 시 해당 일자리만 표시
- 프로필 편집과 신청 확인·결과의 이름 기반 라우팅
- 등록되지 않은 경로의 홈 복구 안내
- API 환경 설정과 응답 성공 여부 판별
- 인증 토큰 저장·삭제 계약
- Mock 공고 Repository 필터링
- Provider override, 필터 변경 재조회, 비동기 오류 상태
- 신청 확정·대기 순번·신청 불가·취소 결과 표시
- 신청 중 중복 요청 방지와 실패 요청 재시도
- 알림, 음성 검색, 반응형 레이아웃, 접근성 흐름
- 로그인 화면의 구직자·구인자 역할 선택과 역할별 로그인 결과
- 구인자 공고 목록의 로딩·빈 상태·오류·재시도
- 공고 작성 폼 검증, 등록 전 확인, 등록 완료 후 목록 반영
- 공고 상세의 확정자 명단 표시와 마감·취소(확인 다이얼로그, 처리 중 중복 요청 방지)
- 공고 작성 폼에 성별·연령 조건 입력란이 존재하지 않는지 확인

실행 명령은 다음과 같음.

```powershell
flutter analyze
flutter test
```

최근 검증 결과는 다음과 같음.

- Dart 정적 분석 오류 및 경고 없음
- 전체 테스트 108개 통과 (테스트 파일 31개)
- `lib`, `test` 전체 Dart 포맷 적용 완료

## Flutter 실행 주의사항

과거 `flutter analyze`와 `flutter test`를 동시에 실행했을 때 출력 없이 대기하다 시간 초과된 적이 있음. 확인 결과 앱 코드 오류가 아니라 동시 실행과 Flutter SDK 캐시 권한이 관련된 문제였음.

### 예방 방법

- `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run`을 처음에는 순서대로 실행함.
- Android Studio에서 실행·빌드·분석 중이면 완료된 뒤 터미널 명령을 실행함.
- 같은 프로젝트에서 여러 Flutter 명령을 동시에 실행하지 않음.
- 제한된 실행 환경에서는 Flutter SDK의 `bin/cache` 쓰기 권한을 확인함.

### 명령이 계속 대기할 때

1. Android Studio의 실행·디버그 세션을 정상적으로 중지함.
2. 다른 터미널에서 실행 중인 Flutter 명령을 종료함.
3. 새 터미널에서 아래 명령을 하나씩 실행함.

```powershell
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter run
```

빌드 산출물이 손상된 경우에만 `flutter clean`을 실행하고 의존성을 다시 받음.

```powershell
flutter clean
flutter pub get
flutter run
```

모든 `dart` 또는 `java` 프로세스를 무조건 강제 종료하면 Android Studio와 다른 프로젝트까지 종료될 수 있음. 이 프로젝트에서 시작한 프로세스인지 확인하고 IDE의 중지 기능을 우선 사용함.
