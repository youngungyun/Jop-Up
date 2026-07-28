# JobUp AI 에이전트 워크플로우 (v0.3)

> **기준 문서**: `JobUp_AI에이전트_워크플로우_초안 (1).md` v0.2  
> **v0.3 목적**: v0.2의 "지금 정해야 할 것"을 현재 결정·보류 상태로 정리하고, LLM 호출의 1차 구현 범위를 확정한다.

---

## 0. 한 줄 정의

시니어 사용자의 음성·텍스트 요청을 받아, 로컬 STT와 GMS LLM을 통해 일자리 검색을 안내하고 기존 신청 화면으로 연결하는 AI 서비스.

---

## 1. 1차 구현 범위

1. Flutter가 음성 또는 텍스트를 FastAPI로 전송한다.
2. 음성은 로컬 GPU 기반 faster-whisper `turbo` 모델로 텍스트 변환한다.
3. FastAPI가 GMS의 OpenAI 호환 엔드포인트에 `gpt-4o-mini`를 호출한다.
4. LLM 응답을 프론트에 그대로 전달한다.

1차에서는 **단일 대화 응답 API**를 먼저 완성한다. Spring 검색 tool, 세션 저장, 다중 턴 슬롯 채우기는 Spring API 계약이 확정된 뒤 연결한다.

```
Flutter
  ├─ 음성 파일 ──> FastAPI /api/stt ──> 텍스트
  └─ 텍스트 ────> FastAPI /api/agent/messages
                         │
                         ▼
                GMS /v1/chat/completions
                         │
                         ▼
                     gpt-4o-mini
```

---

## 2. LLM 호출 계약

### FastAPI 공개 엔드포인트

```text
POST /api/agent/messages
```

요청:

```json
{
  "message": "집 근처에서 오전에 할 수 있는 일을 찾아줘"
}
```

응답:

```json
{
  "reply": "원하시는 조건을 확인해 드릴게요. 어느 날짜에 일하고 싶으세요?"
}
```

### GMS 호출 방식

```text
POST https://gms.ssafy.io/gmsapi/api.openai.com/v1/chat/completions
Authorization: Bearer {GMS_API_KEY}
model: gpt-4o-mini
```

- API 키는 FastAPI 서버 환경 변수에만 저장한다.
- 프론트는 GMS API를 직접 호출하지 않는다.
- 1차 응답은 일반 JSON으로 반환한다. 스트리밍은 채팅 화면에서 필요한 것이 확인될 때 추가한다.

---

## 3. 역할 분리

| 구간 | 담당 | 책임 |
|---|---|---|
| 음성 인식 | FastAPI / faster-whisper | 음성 파일을 한국어 텍스트로 변환 |
| 대화 생성 | GMS LLM | 쉬운 한국어 질문·안내 문장 생성 |
| 검색·자격·신청 | Spring Boot | 공고 조회, 사용자 권한 검증, 실제 신청 처리 |
| 화면 표시·버튼 | Flutter | 카드 표시와 사용자의 신청 확정 입력 |

AI는 공고를 추천하고 설명하지만, 사용자의 명시적인 버튼 입력 없이 신청을 실행하지 않는다.

---

## 4. 구현 단계

### 단계 A — LLM 연결 `[현재]`

- `GMS_API_KEY`, `GMS_BASE_URL` 환경 변수 추가
- 기존 `MessageRequest`, `MessageResponse` 재사용
- `agent.py`의 플레이스홀더를 GMS 호출 함수로 교체
- `POST /api/agent/messages` 구현
- 실제 외부 호출 없이 단위 테스트로 요청·응답 변환 확인

### 단계 B — 대화형 검색

- FastAPI가 현재 슬롯 상태를 계산해 프롬프트에 주입하는 **하이브리드 방식** 적용
- Spring `search_jobs` 계약 확정 후 tool 호출 연결
- 검색 전 한 문장으로 조건을 확인

### 단계 C — 세션과 결과 연결

- Spring의 세션·인증 처리 방식에 맞춰 대화 상태 저장 위치 결정
- 공고 카드 선택 후 기존 신청 확인 화면으로 이동

---

## 5. 결정 현황

| 항목 | 상태 | 결정 또는 다음 행동 |
|---|---|---|
| 신체강도 | 보류 | MVP에서 제외. 검색 품질 필요 시 AI 레이어 업종 매핑으로 추가 |
| 업종 카테고리 | 보류 | Spring의 실제 카테고리 목록을 받은 뒤 동일 값으로 통일 |
| AI 범위 | 결정 | 검색·안내 담당. 신청은 사용자가 버튼으로 확정 |
| 대화 제어 | 결정 | LLM 주도에 코드가 슬롯 상태를 주입하는 하이브리드 방식 |
| 질문 수 상한 | 보류 | 15개는 시니어 UX에 과도할 수 있으므로 실제 테스트 후 확정 |
| 세션 저장소 | 보류 | Spring의 인증·세션 구조 확인 후 Redis 또는 DB 결정 |
| STT | 결정 | FastAPI 내부 faster-whisper `turbo`, CUDA GPU 사용 |
| LLM 모델 | 결정 | GMS `gpt-4o-mini` |
| 집 근처 반경 | 보류 | 위치 정보 제공 방식과 Spring 검색 파라미터 확인 후 결정 |
| OCR 연동 | 결정 | 일자리 대화 워크플로우와 분리 유지 |

---

## 6. 완료 기준

- 서버에 `GMS_API_KEY`가 있을 때 `/api/agent/messages`가 한국어 응답을 반환한다.
- API 키가 없거나 GMS 호출이 실패하면 사용자에게 내부 설정값이 노출되지 않는 오류를 반환한다.
- 프론트는 STT 결과 또는 직접 입력한 텍스트를 동일한 메시지 API에 보낼 수 있다.

---

## 7. 다음 결정 순서

1. Spring의 `search_jobs` 요청·응답 계약 확정
2. 업종 카테고리와 기본 검색 반경 확정
3. 세션 저장 책임(Spring/FastAPI) 확정
4. 검색 tool 호출과 다중 턴 슬롯 채우기 구현
