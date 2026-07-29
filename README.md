# 잡업 (Job Up)

**5060 시니어를 위한 초단기 일자리 매칭 서비스.**

이력서와 면접 없이 동네 일자리를 찾아 선착순으로 확정하고, QR로 출퇴근을 인증한 뒤 퇴근 즉시 정산받는 흐름을 목표로 한다.

기획 배경과 문제 정의는 [docs/기획서_v1.md](docs/기획서_v1.md)와 [docs/광주_2반_C205_기획서_v2.md](docs/광주_2반_C205_기획서_v2.md)에 있다.

---

## 저장소 구성

| 경로 | 내용 | 주요 기술 |
| --- | --- | --- |
| [`backend/JobUp`](backend/JobUp) | REST API 서버 | Spring Boot 4.1 · Java 25 · MySQL 8.4 · Flyway · JPA |
| [`frontend/jobup_flutter_proto`](frontend/jobup_flutter_proto) | Android 앱 | Flutter 3.44.6 · Riverpod |
| [`AI`](AI) | OCR·STT·에이전트 API | FastAPI · PaddleOCR · faster-whisper |
| [`docs`](docs) | 기획서, 요구사항 명세, ERD, 회의록 | |
| [`Jenkinsfile`](Jenkinsfile) | CI 파이프라인 | Jenkins |

세 서비스는 이렇게 맞물린다.

```
Flutter 앱  ──HTTP──>  Spring (:8080)  ──HTTP──>  FastAPI (:8000)
                            │                         │
                        MySQL (:3306)            PaddleOCR / Whisper
```

앱은 Spring만 호출한다. AI 서비스는 Spring이 대신 호출하므로 앱에서 직접 부르지 않는다.

---

## 로컬 실행

### 1. 사전 준비

| 도구 | 버전 | 비고 |
| --- | --- | --- |
| JDK | **25** | `build.gradle.kts`의 toolchain이 25로 고정돼 있다 |
| Flutter | **3.44.6** | CI가 이 버전에 고정돼 있다 |
| Python | 3.12 | AI 서비스용 |
| Docker | | MySQL 컨테이너용 |
| Android Studio | | 에뮬레이터 또는 실기기 |

### 2. 환경 변수

저장소 루트에 `.env`를 만든다 (git에서 제외됨).

```
KAKAO_CLIENT_ID=
KAKAO_NATIVE_APP_KEY=
NAVER_CLIENT_ID=
NAVER_CLIENT_SECRET=
JUSO_CONFIRM_KEY=
API_BASE_URL=
```

| 키 | 쓰이는 곳 | 발급처 / 비고 |
| --- | --- | --- |
| `KAKAO_CLIENT_ID` | 백엔드 — 카카오 ID 토큰 검증 | Kakao Developers |
| `KAKAO_NATIVE_APP_KEY` | 앱 — 카카오 SDK 초기화 | Kakao Developers |
| `NAVER_CLIENT_ID` / `_SECRET` | 앱 — 네이버 로그인 SDK | Naver Developers |
| `JUSO_CONFIRM_KEY` | 백엔드 — 도로명주소 검색 | [juso.go.kr](https://business.juso.go.kr) |
| `API_BASE_URL` | 앱 — 바라볼 서버 주소 | 비우면 `http://10.0.2.2:8080`. 런타임이 아니라 빌드 시 `--dart-define`으로 주입한다 |

AI 서비스는 `AI/.env`를 따로 쓴다. [AI/README.md](AI/README.md) 참고.

### 3. DB

```bash
cd backend/JobUp && docker compose up -d
```

MySQL 8.4가 `localhost:3306`에 뜬다 (DB `jobup`, 계정 `root` / `ssafy`). 스키마는 서버가 시작할 때 Flyway가 만든다.

### 4. 백엔드

```bash
cd backend/JobUp && ./gradlew bootRun
```

`http://localhost:8080` — API 문서는 `http://localhost:8080/swagger-ui.html`

### 5. 앱

```bash
cd frontend/jobup_flutter_proto && flutter run
```

앱은 `http://10.0.2.2:8080`(에뮬레이터에서 본 호스트의 localhost)을 기본 API 주소로 쓴다.

**OAuth 없이 화면만 확인하려면** mock 인증 모드로 띄운다. 카카오·네이버 키가 없어도 로그인 화면을 통과할 수 있다.

```bash
flutter run --dart-define=USE_MOCK_AUTH=true
```

다른 서버를 보게 하려면 주소를 주입한다.

```bash
flutter run --dart-define=API_BASE_URL=https://api.example.com
```

### 6. AI 서비스 (선택)

OCR·STT 기능을 쓸 때만 필요하다.

```bash
cd AI && pip install -r requirements.txt && uvicorn app.main:app --reload
```

---

## API 개요

Spring 서버가 제공하는 엔드포인트다. 전체 명세는 Swagger UI에서 확인한다.

| 메서드 | 경로 | 설명 |
| --- | --- | --- |
| POST | `/api/auth/login` | 소셜 토큰으로 로그인 |
| POST | `/api/auth/signup/verify` | 가입 가능 여부 확인 |
| POST | `/api/auth/signup` | 회원가입 |
| POST | `/api/auth/refresh` | 액세스 토큰 재발급 |
| POST | `/api/auth/logout` | 로그아웃 |
| GET | `/api/job-posts` | 시군구 기준 공고 목록 |
| GET | `/api/job-posts/{id}` | 공고 상세 |
| GET | `/api/job-posts/my` | 내가 올린 공고 |
| POST | `/api/job-posts` | 공고 등록 |
| PUT | `/api/job-posts/{id}` | 공고 수정 |
| POST | `/api/job-posts/{id}/cancel` | 공고 취소 |
| GET | `/api/addresses` | 도로명주소 검색 |
| POST | `/api/ai/ocr` | 자격증 이미지·PDF 인식 |
| POST | `/api/ai/stt` | 음성 파일 텍스트 변환 |

인증은 자체 발급 JWT(HS256)를 쓴다. 액세스 토큰 2시간, 리프레시 토큰 180일이다.

---

## 확정된 설계 결정

기획서에서 열어 두었던 항목 중 구현으로 확정된 것들이다.

| 항목 | 결정 | 근거 |
| --- | --- | --- |
| 서비스명 | **잡업 / Job Up** | |
| 위치 탐색 | **행정구역(시군구) 기준** | 기획서 5.5절 A안. 지오코딩·위치 권한 없이 동작한다 |
| 매칭 | **선착순 즉시확정 + 대기열** | 기획서 5.1절 |
| 소셜 로그인 | **카카오 + 네이버** | 기획서는 카카오만 명시했으나 둘 다 구현 |
| 자격증 검증 | **OCR로 자격증명 추출** | 기획서는 mock 처리로 범위를 그었으나 AI 서비스로 실제 인식 |

---

## 테스트

```bash
# 백엔드
cd backend/JobUp && ./gradlew check

# 앱
cd frontend/jobup_flutter_proto && flutter analyze && flutter test

# AI
cd AI && python -m pytest tests -v
```

CI는 [`Jenkinsfile`](Jenkinsfile)에 있다. `Verify`(백엔드 테스트 · 앱 분석·테스트 · AI 테스트)를 병렬로 돌린 뒤 `Build`(bootJar · debug APK)로 넘어간다. 각 단계는 해당 경로에 변경이 있을 때만 실행된다.

---

## 브랜치와 커밋 규약

- 브랜치: `type_FE_기능_작업명` (예: `feat_FE_UI_화면구성개선`)
- 커밋: `type:[FE]_기능_작업명` (예: `feat:[FE]_홈_공고목록중심UI개편`)

`dev`가 통합 브랜치이고, 기능 브랜치는 MR로 `dev`에 병합한다.
