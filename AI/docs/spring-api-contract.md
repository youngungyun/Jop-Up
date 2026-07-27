# AI ↔ Spring API 계약 (MVP)

## 목적과 경계

FastAPI AI 서비스는 대화 상태, 자연어 조건 추출, 결과 요약만 담당한다. 회원 정보·공고 조회·선택 가능 여부 판정은 Spring이 담당한다. FastAPI는 Flutter가 전달한 `Authorization: Bearer <access-token>`을 Spring 호출에 그대로 전달하며, `memberId`를 요청값으로 받거나 신뢰하지 않는다.

이 문서는 AI가 Spring을 호출하기 위한 계약 초안이다. 아래 `기존` 항목 외 경로는 Spring 구현이 필요하다.

## 공통 규약

- Base URL: `SPRING_BASE_URL` 환경 변수 (예: `http://localhost:8080`)
- 인증: `Authorization: Bearer <access-token>`
- 콘텐츠 타입: `application/json; charset=utf-8`
- 시간: ISO-8601, KST 기준 오프셋 포함 (`2026-07-24T09:00:00+09:00`)
- 금액: 원 단위 정수
- AI는 토큰·전화번호·상세주소를 로그/LLM 프롬프트에 저장하지 않는다.
- Spring 오류는 FastAPI가 사용자 친화 문구로 바꾸되, HTTP 상태와 `code`는 내부 로그에 보존한다.

성공 응답은 본문을 그대로 반환한다. 오류 응답 형식은 아래로 통일한다.

```json
{
  "code": "JOB_NOT_FOUND",
  "message": "공고를 찾을 수 없습니다."
}
```

## 1. 유저 컨텍스트 API

대화 시작 시 한 번만 호출한다. AI는 이름·전화번호가 아니라 탐색에 필요한 최소 정보만 받는다.

`GET /api/ai/users/me/context`  **[신규]**

```json
{
  "memberId": 12,
  "role": "WORKER",
  "interestDistricts": [
    { "sigunguCode": "29110", "sido": "광주광역시", "sigungu": "동구" },
    { "sigunguCode": "29140", "sido": "광주광역시", "sigungu": "서구" }
  ]
}
```

- `WORKER`가 아니면 `403 WORKER_REQUIRED`.
- 관심 지역이 없으면 `interestDistricts: []`로 반환한다. AI는 지역을 한 번 질문한다.
- `memberId`는 AI 내부 호출 상관관계와 선택 API에만 사용하며 LLM 입력에 포함하지 않는다.

## 2. 공고 검색 API

`POST /api/ai/job-posts/search`  **[신규]**

기존 `GET /api/job-posts?sigunguCode=...`는 시군구 목록 조회용이다. 자연어 검색에는 날짜·시간·근무시간·직종 필터와 신청 가능 여부가 필요하므로, 기존 API를 확장하지 않고 AI 전용 검색 API를 둔다.

### 요청

```json
{
  "workDate": "2026-07-25",
  "timeSlot": "MORNING",
  "maxHours": 4,
  "categories": ["계산", "안내", "접수"],
  "sigunguCodes": ["29110", "29140"],
  "limit": 5
}
```

| 필드 | 필수 | 규칙 |
| --- | --- | --- |
| `workDate` | 예 | 근무 시작일 기준, `YYYY-MM-DD` |
| `timeSlot` | 아니오 | `MORNING`, `AFTERNOON`, `EVENING` 중 하나 |
| `maxHours` | 아니오 | 1 이상 정수. `workEndAt - workStartAt`이 이하여야 함 |
| `categories` | 아니오 | AI의 신체 강도 매핑 결과. 비어 있으면 직종 필터 없음 |
| `sigunguCodes` | 예 | 유저 관심 지역 또는 대화에서 확정한 지역, 1개 이상 |
| `limit` | 아니오 | 1~5, 기본 5 |

### 응답

```json
{
  "items": [
    {
      "jobPostId": 101,
      "title": "마트 계산 보조",
      "category": "계산",
      "workStartAt": "2026-07-25T09:00:00+09:00",
      "workEndAt": "2026-07-25T13:00:00+09:00",
      "pay": 50000,
      "addressSummary": "광주광역시 동구",
      "remainingCount": 2,
      "applicationDeadline": "2026-07-24T18:00:00+09:00",
      "canApply": true,
      "unavailableReason": null
    }
  ]
}
```

- Spring은 `OPEN`, 신청 마감 전, 잔여 인원 양수인 공고만 검색 대상에 포함한다.
- `canApply`는 로그인 사용자의 기존 신청·확정 일정 등 도메인 규칙까지 Spring이 판정한다. FastAPI가 추정하지 않는다.
- `addressBase`, `addressDetail`, `description`은 카드 검색 응답에 포함하지 않는다. 상세에서만 제공한다.

## 3. 선택 관련 API

AI는 공고를 자동 신청하지 않는다. 사용자가 카드에서 하나를 고른 뒤, Spring이 최신 상태와 신청 가능 여부를 다시 확인한다.

### 3-1. 선택 공고 상세

`GET /api/ai/job-posts/{jobPostId}`  **[신규]**

```json
{
  "jobPostId": 101,
  "title": "마트 계산 보조",
  "description": "고객 응대와 계산을 도와주세요.",
  "category": "계산",
  "workStartAt": "2026-07-25T09:00:00+09:00",
  "workEndAt": "2026-07-25T13:00:00+09:00",
  "pay": 50000,
  "addressBase": "광주광역시 동구 예술길 1",
  "remainingCount": 2,
  "applicationDeadline": "2026-07-24T18:00:00+09:00",
  "canApply": true,
  "unavailableReason": null
}
```

공고가 없으면 `404 JOB_NOT_FOUND`, 모집 마감·취소·정원 마감 등으로 선택할 수 없으면 `canApply: false`와 사유를 반환한다.

### 3-2. 선택 확정 전 검증

`POST /api/ai/job-selections`  **[신규]**

```json
{ "jobPostId": 101 }
```

```json
{
  "jobPostId": 101,
  "selectable": true,
  "reason": null,
  "nextAction": "OPEN_APPLICATION"
}
```

- 이 API는 **선택 검증만** 수행하며 신청 레코드·정원·확정 인원을 변경하지 않는다.
- 사용자가 선택하는 순간의 경합을 고려해 상세 조회 결과를 재검증한다.
- 불가 시 `200`과 `selectable: false`로 이유를 반환한다. 기술 오류와 구분하기 위해 `409`를 사용하지 않는다.
- 신청은 기존 신청 화면으로 넘긴다. 실제 신청 API는 별도 도메인 구현 뒤 추가한다.

## FastAPI 호출 순서

```text
대화 시작  → GET /api/ai/users/me/context
조건 충족  → POST /api/ai/job-posts/search
카드 선택  → GET  /api/ai/job-posts/{id}
선택 확인  → POST /api/ai/job-selections
신청 화면  → Flutter의 기존 신청 흐름
```

## 구현 우선순위

1. `GET /api/ai/users/me/context`
2. `POST /api/ai/job-posts/search`
3. `GET /api/ai/job-posts/{jobPostId}`
4. `POST /api/ai/job-selections`

현재 `job_post`에는 `category` 필드가 없으므로 검색 API 구현 전에 공고 직종의 저장 위치와 목록을 확정해야 한다. 신체 강도(`낮음/보통/높음`)는 FastAPI의 직종 목록 매핑으로만 처리하고 Spring에는 전달하지 않는다.

## 결정이 필요한 항목

- 공고 직종을 `job_post.category` 단일 값으로 저장할지, 별도 직종 테이블/다중 태그로 둘지
- 신청 가능 판정에 포함할 규칙(시간 중복, 패널티, 이미 신청함, 자격증 등)
- 관심 지역이 없는 사용자의 기본 검색 지역과 최대 검색 반경
