# OAuth 아키텍처 - FE 전달사항

## 담당 구분

| 구분 | 담당 범위 |
|---|---|
| 성준 | OAuth 로그인·회원가입, 카카오·네이버 SDK 연동, Signup Token 관리, 토큰 보안 저장소, 공통 API Client의 Bearer 헤더·401 재발급, 세션 복원, 로그아웃 처리, 인증 상태 기반 라우팅 |
| 원근 | `employer`, `schedule`, `attendance`, `settlement`, `notifications` 화면에서 공통 인증 상태와 API Client 사용, 원근 소유 화면에 배치되는 로그아웃 버튼 및 화면 반응 |

### 구현 경계

1. OAuth와 앱 인증 인프라는 성준 영역인 `features/auth`, `src/app`에서 관리
2. 원근 담당 화면에서는 access token, refresh token 또는 토큰 저장소를 직접 조회하거나 변경하지 않음
3. 원근 담당 API 요청은 성준이 제공하는 공통 API Client를 사용하여 access token 자동 첨부와 401 재발급 처리를 공유
4. 원근 담당 화면에서 로그아웃을 실행할 때는 공통 `AuthNotifier.logout()`만 호출
5. 로그아웃 API 호출, refresh token 전송, 로컬 토큰 삭제 및 로그인 화면 이동은 성준 인증 로직에서 처리
6. 공통 인증 모델이나 API 인터페이스 변경이 필요하면 변경 범위와 이유를 먼저 공유하고 작은 별도 변경으로 처리

---

### 1. 소셜 로그인 토큰 전달 — 성준

1. Flutter 앱에서 카카오 SDK와 네이버 SDK를 사용하여 소셜 로그인을 진행 (성준)
2. 소셜 로그인 성공 후 발급받은 토큰과 소셜 제공자 구분값을 백엔드에 전달 (성준)

   2-1. 카카오: **id token** 전달
   2-2. 네이버: **access token** 전달
   2-3. 소셜 제공자 구분값: `KAKAO` 또는 `NAVER`

3. 소셜 토큰은 신규 회원과 기존 회원을 확인하는 용도로만 사용
4. 로그인 완료 후 앱 인증에는 백엔드가 발급한 access token과 refresh token을 사용

---

### 2. 신규 회원 추가정보 전달 — 성준

1. 백엔드가 신규 회원에게 발급한 **Signup Token**을 회원가입 흐름 동안 보관 (성준)
2. 사용자에게 회원가입에 필요한 추가정보를 입력받음 (성준)

   2-1. 사용자 역할: 구직자 또는 구인자
   2-2. 이름
   2-3. 전화번호
   2-4. SMS 인증 완료를 증명하는 값
   2-5. 그 밖에 백엔드 API 명세에서 지정한 필수 정보

3. Signup Token과 추가정보를 함께 백엔드 회원가입 API로 전달 (성준)
4. 회원가입 완료 후 Signup Token을 삭제

---

### 3. 백엔드 토큰 저장 및 전송 — 성준

1. 백엔드가 발급한 **access token과 refresh token**을 앱의 보안 저장소에 저장 (성준)
2. 인증이 필요한 API 요청에는 다음 형식으로 access token을 포함 (성준)

```http
Authorization: Bearer {accessToken}
```

3. 로그아웃 또는 토큰 재발급 실패 시 저장된 access token과 refresh token을 모두 삭제 (성준)

---

### 4. 앱 실행 시 세션 복원 — 성준

1. 앱 실행 시 카카오 또는 네이버 로그인을 다시 요청하지 않음 (성준)
2. 보안 저장소에 저장된 백엔드 토큰으로 기존 세션 복원을 시도 (성준)
3. access token이 유효하면 사용자 정보 조회 후 로그인 상태로 전환
4. access token이 만료되어 401 응답을 받으면 refresh token으로 토큰 재발급 요청
5. 재발급 성공 시 새 토큰을 저장하고 사용자 정보 요청을 한 번 재시도
6. 재발급 실패 시 저장된 토큰을 삭제하고 로그아웃 상태로 전환

---

### 5. 401 응답 처리 — 성준

1. 인증이 필요한 일반 API에서 `401 Unauthorized` 응답을 받으면 토큰 재발급을 한 번 요청 (성준)
2. 재발급 성공 시 새 토큰을 저장하고 실패했던 원래 API 요청을 한 번만 재시도 (성준)
3. 여러 API 요청에서 동시에 401이 발생해도 refresh 요청은 하나만 실행 (성준)
4. 로그인, 회원가입 및 토큰 재발급 요청에는 401 자동 재시도를 적용하지 않음 (성준)
5. 재발급 실패 또는 재시도한 요청에서 다시 401이 발생하면 다음과 같이 처리 (성준)

   5-1. 저장된 access token과 refresh token 삭제
   5-2. 사용자 인증 상태를 로그아웃으로 전환
   5-3. 로그인 화면으로 이동

---

### 6. 로그아웃 처리 — 성준·원근 경계

1. 원근 소유 화면에 로그아웃 버튼이 있는 경우 버튼 UI와 사용자 입력 처리는 원근이 담당
2. 원근 담당 화면은 공통 `AuthNotifier.logout()`을 호출하고 토큰을 직접 처리하지 않음
3. 보안 저장소에서 refresh token을 조회 (성준)
4. 로그아웃 요청 시 refresh token을 백엔드 로그아웃 API로 전송하여 서버의 토큰 폐기를 요청 (성준)
5. 백엔드 로그아웃 요청의 성공 여부와 관계없이 앱의 access token과 refresh token을 모두 삭제 (성준)
6. 사용자 정보와 인증 상태를 초기화한 후 로그인 화면으로 이동 (성준)

---

## 로컬 OAuth 실행 설정

OAuth 키는 저장소에 커밋하지 않고
`frontend/jobup_flutter_proto/android/local.properties`에 다음 값을 추가한다.

```properties
KAKAO_NATIVE_APP_KEY=카카오_네이티브_앱_키
NAVER_CLIENT_ID=네이버_클라이언트_ID
NAVER_CLIENT_SECRET=네이버_클라이언트_SECRET
NAVER_CLIENT_NAME=JobUp
```

카카오 SDK 초기화에도 같은 키가 필요하므로 앱 실행 시 다음 값을 전달한다.

```shell
flutter run --dart-define=KAKAO_NATIVE_APP_KEY=카카오_네이티브_앱_키
```

- 카카오 개발자 콘솔에서 OpenID Connect를 활성화해야 `id token`이 발급된다.
- 카카오 Android 플랫폼에 실제 application ID와 개발용 키 해시를 등록해야 한다.
- 네이버 개발자 콘솔의 Android 패키지명은 실제 application ID와 일치해야 한다.

## 현재 백엔드 계약 차이

2026년 7월 27일 현재 백엔드 구현을 기준으로 확인된 차이이다.

1. 실제 인증 경로는 `/api/auth/login`, `/api/auth/signup`, `/api/auth/refresh`이다.
2. refresh 응답은 새 access token만 반환하며 refresh token rotation은 하지 않는다.
3. 로그아웃·refresh token 폐기 API는 아직 없다.
4. 세션 복원용 사용자 정보 조회 API는 아직 없다.
5. 회원가입 요청에는 SMS 인증 완료를 증명하는 필드가 아직 없다.

3~5번은 프론트에서 임의 필드나 엔드포인트를 만들지 않고 백엔드 계약이 추가된 뒤 연결한다.
