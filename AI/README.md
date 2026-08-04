# JobUp AI Service

잡업의 OCR·STT·에이전트 처리를 담당하는 **FastAPI 서비스**.

Flutter 앱은 이 서비스를 직접 호출하지 않는다. Spring 서버(`/api/ai/*`)가 앞단에서 받아 이 서비스로 넘긴다.

```
Flutter 앱  ──>  Spring (:8080)  ──>  FastAPI (:8000)
```

## 기능

| 엔드포인트 | 하는 일 | 모델 |
| --- | --- | --- |
| `POST /api/ocr` | 자격증 이미지·PDF에서 자격증명 추출 | PaddleOCR |
| `POST /api/stt` | 음성 파일을 한국어 텍스트로 변환 | faster-whisper `medium` |
| `POST /api/internal/agent/start` | Spring이 전달한 프로필 컨텍스트로 첫 질문 생성 | `gpt-4o-mini` (SSAFY GMS 경유) |
| `POST /api/internal/agent/messages` | 조건을 누적하고 다음 질문 또는 목록 이동 신호 반환 | `gpt-4o-mini` (SSAFY GMS 경유) |

### 입력 제약

| | 허용 형식 | 최대 크기 |
| --- | --- | --- |
| OCR | PDF, JPG/JPEG, PNG, WEBP | 10MB |
| STT | AAC, FLAC, M4A, MP3, OGG, OPUS, WAV, WEBM | 25MB |

형식이 맞지 않거나 빈 파일이면 400, 크기를 넘으면 413을 돌려준다.

## GPU

**OCR과 STT는 GPU를 쓴다.** faster-whisper가 `device="cuda"`, `compute_type="float16"`으로 고정돼 있고, 의존성도 `paddlepaddle-gpu`다. CUDA를 쓸 수 있는 환경이 필요하다.

두 기능은 하나의 세마포어로 동시 실행 수를 제한한다. 기본값은 2이며 `GPU_CONCURRENCY`로 조절한다. 상한에 걸린 요청은 실패하지 않고 순서를 기다린다.

## 실행

### 1. 의존성

```bash
cd AI
pip install -r requirements.txt
```

### 2. 환경 변수

`AI/.env`를 만든다. `.env.example`을 복사해서 채우면 된다.

```
GMS_API_KEY=
AI_INTERNAL_API_KEY=
GPU_CONCURRENCY=2
```

| 키 | 기본값 | 설명 |
| --- | --- | --- |
| `GMS_API_KEY` | (없음) | 에이전트용 LLM 키. 비우면 내부 에이전트 API가 503을 반환한다. OCR·STT는 영향 없다 |
| `GMS_BASE_URL` | `https://gms.ssafy.io/gmsapi/api.openai.com/v1` | LLM 엔드포인트 |
| `AI_INTERNAL_API_KEY` | (없음) | Spring의 `AI_INTERNAL_API_KEY`와 같은 서버 간 공유 키 |
| `GPU_CONCURRENCY` | `2` | OCR·STT 동시 실행 상한 |

### 3. 서버

```bash
uvicorn app.main:app --reload
```

`http://localhost:8000` — API 문서는 `http://localhost:8000/docs`

Spring이 이 서비스를 찾는 주소는 백엔드 쪽 `AI_API_URL`로 지정한다. 기본값은 `http://localhost:8000`이다.

## 테스트

```bash
cd AI && python -m pytest tests -v
```

CI에서는 `python:3.12-slim` 이미지로 돌리며, PaddleOCR이 요구하는 `libgl1`, `libglib2.0-0`를 먼저 설치한다.

## 구조

```
AI/
├─ app/
│  ├─ main.py      FastAPI 앱과 OpenAPI 메타데이터
│  ├─ api.py       라우터 — 업로드 검증, 임시 파일 처리, GPU 세마포어
│  ├─ OCR.py       PaddleOCR 로딩과 자격증명 추출
│  ├─ STT.py       faster-whisper 로딩과 음성 변환
│  ├─ agent.py     LLM 호출
│  ├─ config.py    pydantic-settings 기반 환경 변수
│  ├─ schemas.py   요청·응답 모델
│  └─ spring.py    Spring 호출용 자리 (아직 placeholder)
└─ tests/
```

모델은 첫 요청 때 지연 로딩된다. 그래서 서버가 뜬 직후 첫 OCR·STT 요청은 느리다.
