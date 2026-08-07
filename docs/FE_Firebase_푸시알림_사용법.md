# JobUp Firebase 푸시 알림 사용법

JobUp Flutter Android 앱을 실제 API 모드로 실행하고 Firebase Console에서 테스트 푸시를 보내는 방법을 정리한다.

## 1. Firebase Android 설정

팀별 `google-services.json`을 아래 위치에 둔다.

```text
frontend/jobup_flutter_proto/android/app/google-services.json
```

파일에 등록된 Android 패키지명은 앱의 `com.example.jobup`과 일치해야 한다. 이 파일은 Git에서 무시되므로 각 팀원이 별도로 전달받아 배치한다.

> `google-services.json`, 서비스 계정 키, 카카오 앱 키와 FCM 토큰은 공개 채팅이나 Git에 올리지 않는다.

## 2. 실제 연동 모드로 실행

저장소 루트에서 Flutter 프로젝트로 이동한다.

```powershell
cd frontend\jobup_flutter_proto
```

PowerShell에서 한 줄로 실행한다.

```powershell
flutter run --dart-define=API_BASE_URL=http://jobup-dev-alb-62957473.ap-northeast-2.elb.amazonaws.com --dart-define=KAKAO_NATIVE_APP_KEY=<카카오_네이티브_앱_키> --dart-define=ENABLE_NOTIFICATIONS=true --dart-define=USE_MOCK_AUTH=false
```

여러 줄로 작성할 때는 백틱을 사용한다.

```powershell
flutter run `
  --dart-define=API_BASE_URL=http://jobup-dev-alb-62957473.ap-northeast-2.elb.amazonaws.com `
  --dart-define=KAKAO_NATIVE_APP_KEY=<카카오_네이티브_앱_키> `
  --dart-define=ENABLE_NOTIFICATIONS=true `
  --dart-define=USE_MOCK_AUTH=false
```

`.env`를 사용한다면 실제 파일 위치에 맞게 경로를 지정한다.

```powershell
flutter run --dart-define-from-file=<env_파일_경로>
```

`.env`가 저장소 루트에 있으면 Flutter 프로젝트 기준 경로는 다음과 같다.

```powershell
flutter run --dart-define-from-file=../../.env
```

`.env`에는 다음 값이 필요하다.

```dotenv
API_BASE_URL=http://jobup-dev-alb-62957473.ap-northeast-2.elb.amazonaws.com
KAKAO_NATIVE_APP_KEY=<카카오_네이티브_앱_키>
ENABLE_NOTIFICATIONS=true
USE_MOCK_AUTH=false
```

디버그 빌드에서는 알림이 기본적으로 꺼져 있다. `ENABLE_NOTIFICATIONS=true`를 지정해야 하며, `USE_MOCK_AUTH=true`이면 알림 기능이 비활성화된다.

## 3. 알림 권한과 서버 등록

1. 앱을 실행한다.
2. Android 알림 권한을 허용한다.
3. 실제 카카오 로그인을 완료한다.
4. 로그인 후 앱이 FCM 토큰을 백엔드의 `POST /api/device-tokens`로 자동 등록한다.
5. Firebase가 토큰을 갱신하면 앱이 새 토큰을 다시 등록한다.

Android 13 이상에서 권한을 거부했다면 **설정 → 앱 → JobUp → 알림**에서 다시 허용한다.

## 4. 개발 기기의 FCM 토큰 확인

FCM 토큰은 사용자 계정이 아니라 앱이 설치된 기기와 설치본을 식별한다. 기기가 다르거나 앱을 재설치하면 토큰도 달라질 수 있다.

일반 사용에서는 서버에 자동 등록되므로 토큰을 직접 확인할 필요가 없다. Firebase Console에서 특정 기기로 테스트할 때만 아래 명령을 사용한다. 이 방법은 디버그 앱 전용이다.

```powershell
$xml = adb shell run-as com.example.jobup cat shared_prefs/com.google.android.gms.appid.xml
$raw = [regex]::Match(($xml -join "`n"), '<string name="\|T\|403436506116\|\*">([^<]+)</string>').Groups[1].Value
Add-Type -AssemblyName System.Web
$token = ([System.Web.HttpUtility]::HtmlDecode($raw) | ConvertFrom-Json).token
$token | Set-Clipboard
$token
```

실제 토큰 한 줄이 출력되고 클립보드에도 복사된다. 다음 JSON 전체가 아니라 그 안의 `token` 값만 Firebase Console에 입력한다.

```text
{"token":"...","appVersion":"...","timestamp":...}
```

여러 기기가 연결되어 있다면 `adb devices`로 확인한 후 각 `adb` 명령에 `-s <기기_ID>`를 추가한다.

## 5. Firebase Console에서 테스트 전송

1. [JobUp Firebase Cloud Messaging](https://console.firebase.google.com/project/jobup-dev-19f99/messaging)에 접속한다.
2. **Messaging** 또는 **Cloud Messaging**을 연다.
3. **첫 번째 캠페인 만들기** 또는 **새 캠페인 → Firebase 알림 메시지**를 선택한다.
4. 알림 제목과 내용을 입력한다.
5. **테스트 메시지 전송**을 누른다.
6. 복사한 FCM 등록 토큰을 붙여넣고 추가한다.
7. 앱을 홈 버튼으로 백그라운드에 둔다.
8. **테스트**를 눌러 전송한다.

예시:

```text
제목: JobUp 테스트 알림
내용: 푸시 알림 연동이 정상적으로 동작합니다.
```

앱을 Android 설정에서 강제 정지하면 다시 실행하기 전까지 푸시를 받지 못할 수 있다.

## 6. 팀원 권한 부여

프로젝트 소유자 또는 IAM 변경 권한이 있는 사람이 다음 절차를 수행한다.

1. Firebase Console의 **프로젝트 설정(톱니바퀴)**을 연다.
2. **사용자 및 권한 → 멤버 추가**를 선택한다.
3. 팀원의 Google 계정 이메일과 역할을 입력한다.

푸시 알림 작업만 필요하다면 Google Cloud Console의 IAM에서 다음 역할을 부여한다.

- Firebase Cloud Messaging API 관리자
- Firebase 메시징 캠페인 관리자

팀원에게 프로젝트 소유자 권한을 줄 필요는 없다. 권한 반영에는 몇 분이 걸릴 수 있다.

## 7. 문제 해결

### Firebase 초기화 실패

- `android/app/google-services.json`이 있는지 확인한다.
- 파일의 패키지명이 `com.example.jobup`인지 확인한다.
- Google Play 서비스가 포함된 에뮬레이터인지 확인한다.
- Android 설정 변경 후에는 Hot Reload가 아닌 앱 재빌드·재설치를 수행한다.

### 알림이 표시되지 않음

- `ENABLE_NOTIFICATIONS=true`, `USE_MOCK_AUTH=false`인지 확인한다.
- Android의 JobUp 알림 권한을 확인한다.
- 앱을 강제 정지하지 말고 백그라운드에 둔다.

### 팀원 앱이 목업 모드로 실행됨

- `.env`에 `USE_MOCK_AUTH=true`가 있는지 확인한다.
- `--dart-define-from-file` 경로가 실제 `.env` 위치와 일치하는지 확인한다.
- `API_BASE_URL`이 없으면 기본값 `http://10.0.2.2:8080`을 사용하므로 로컬 백엔드가 없을 때 실제 로그인이 실패할 수 있다.

### Firebase Console에서 토큰 오류 발생

- JSON 전체가 아니라 `token` 값 한 줄만 입력했는지 확인한다.
- 재설치 전의 오래된 토큰을 사용하지 않았는지 확인한다.
- 토큰 앞뒤의 공백과 줄바꿈을 제거한다.

### 콘솔 테스트는 성공하지만 서버 알림이 오지 않음

- 로그인 후 `POST /api/device-tokens`가 성공했는지 확인한다.
- 백엔드의 Firebase 기능 및 서비스 계정 설정을 확인한다.
- 콘솔 직접 전송이 성공하면 앱과 Firebase 연결은 정상일 가능성이 높으므로 서버의 토큰 등록과 알림 발생 흐름을 우선 확인한다.

## 참고

- [Firebase Console에서 메시지 전송](https://firebase.google.com/docs/cloud-messaging/send/firebase-console)
- [Firebase IAM 역할](https://firebase.google.com/docs/projects/iam/roles)
- [Firebase 제품별 역할](https://firebase.google.com/docs/projects/iam/roles-predefined-product)
