# JobUp Backend

잡업의 REST API 서버. **Spring Boot 4.1 · Java 25 · MySQL 8.4**.

## 실행

### 1. JDK 25

`build.gradle.kts`의 toolchain이 25로 고정돼 있다. Gradle이 25를 못 찾으면 빌드가 실패한다.

```bash
java -version   # 25 이어야 함
```

IntelliJ가 아닌 터미널에서 돌릴 때 `JAVA_HOME`이 다른 버전을 가리키면 그 경로를 잡아 준다.

### 2. DB

```bash
docker compose up -d
```

MySQL 8.4가 `localhost:3306`에 뜬다.

| | 값 |
| --- | --- |
| 데이터베이스 | `jobup` |
| 계정 | `root` / `ssafy` |
| 타임존 | `Asia/Seoul` |

스키마는 애플리케이션이 시작할 때 **Flyway**가 `src/main/resources/db/migration`을 순서대로 적용해 만든다. 직접 DDL을 실행하지 않는다. `spring.jpa.hibernate.ddl-auto=validate`라서 엔티티와 실제 스키마가 어긋나면 기동에 실패한다.

### 3. 환경 변수

저장소 **루트**의 `.env`에 있는 값을 환경 변수로 넣고 실행한다.

| 키 | 쓰이는 곳 | 없으면 |
| --- | --- | --- |
| `KAKAO_CLIENT_ID` | 카카오 ID 토큰 검증 (audience 확인) | 기동 실패 |
| `JUSO_CONFIRM_KEY` | 도로명주소 검색 API 인증키 | 기동 실패 |
| `AI_API_URL` | FastAPI AI 서비스 주소 | `http://localhost:8000` 사용 |

앞의 두 개는 `application.properties`에서 기본값 없이 `${...}`로 참조하므로 **반드시 있어야 한다.**

### 4. 기동

```bash
./gradlew bootRun
```

- 서버: `http://localhost:8080`
- API 문서: `http://localhost:8080/swagger-ui.html`
- OpenAPI JSON: `http://localhost:8080/v3/api-docs`

## API

| 메서드 | 경로 | 설명 |
| --- | --- | --- |
| POST | `/api/auth/login` | 소셜 토큰으로 로그인. 미가입이면 signup 토큰 반환 |
| POST | `/api/auth/signup/verify` | 가입 가능 여부 확인 |
| POST | `/api/auth/signup` | 회원가입 완료 |
| POST | `/api/auth/refresh` | 액세스 토큰 재발급 |
| POST | `/api/auth/logout` | 리프레시 토큰 폐기 |
| GET | `/api/job-posts?sigunguCode=` | 시군구 기준 모집 중인 공고 목록 |
| GET | `/api/job-posts/{id}` | 공고 상세 |
| GET | `/api/job-posts/my` | 내가 등록한 공고 |
| POST | `/api/job-posts` | 공고 등록 |
| PUT | `/api/job-posts/{id}` | 공고 수정 |
| POST | `/api/job-posts/{id}/cancel` | 공고 취소 |
| GET | `/api/addresses` | 도로명주소 검색 (juso.go.kr 프록시) |
| POST | `/api/ai/ocr` | 자격증 인식 (AI 서비스로 위임) |
| POST | `/api/ai/stt` | 음성 변환 (AI 서비스로 위임) |

### 인증

자체 발급 **JWT(HS256)** 세 종류를 쓴다.

| 토큰 | 만료 | 용도 |
| --- | --- | --- |
| access | 2시간 | API 호출 |
| refresh | 180일 | access 재발급 |
| signup | 30분 | 소셜 인증은 됐으나 아직 가입 전인 상태 |

소셜 로그인은 카카오(ID 토큰 JWKS 검증)와 네이버(userinfo 조회)를 지원한다.

> `application.properties`의 `jwt.secret`은 개발용 고정값이다. 운영 배포 시 반드시 교체해야 한다.

## 구조

```
com.ssafy.jobup
├─ domain/
│  ├─ auth/       소셜 로그인, JWT 발급·검증, 리프레시 토큰
│  ├─ member/     회원 엔티티 (컨트롤러 없음 — auth가 관리)
│  ├─ jobpost/    공고 등록·조회·수정·취소, 자동 마감 스케줄러
│  ├─ address/    도로명주소 검색 프록시
│  └─ ai/         FastAPI AI 서비스 호출
└─ global/
   ├─ config/     OpenAPI 설정
   ├─ entity/     BaseEntity (생성·수정 시각)
   ├─ error/      GlobalExceptionHandler
   └─ security/   JWT 필터, SecurityConfig, UserPrincipal
```

도메인마다 `controller` → `service` → `repository` → `entity` 계층을 둔다.

### 테이블

`V1__init_schema.sql` 기준.

| 테이블 | 내용 |
| --- | --- |
| `member` | 회원. role은 `WORKER` / `EMPLOYER` |
| `oauth_account` | 소셜 계정 연결 |
| `member_refresh_token` | 리프레시 토큰 |
| `job_post` | 공고. `recruit_count` - `filled_count`가 잔여 자리 |
| `member_interest_district` | 회원의 관심 행정구역 (V2) |

공고는 `status`가 `OPEN` / `CLOSED` / `CANCELED` / `COMPLETED`를 오간다. 모집 마감시각이 지난 `OPEN` 공고는 스케줄러가 단일 UPDATE로 일괄 `CLOSED` 처리한다.

## 테스트

```bash
./gradlew check
```

CI는 MySQL 8.4 컨테이너를 띄우고 `SPRING_DATASOURCE_*`를 주입해 같은 명령을 돌린다. 테스트용 설정은 `src/test/resources/application.properties`에 있다.
