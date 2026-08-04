import asyncio
import secrets
from pathlib import Path
from tempfile import NamedTemporaryFile

from fastapi import APIRouter, File, Form, Header, HTTPException, UploadFile

from app.OCR import extract_certificate_names, extract_text
from app.STT import transcribe
from app.agent import run_agent, start_agent
from app.config import AI_INTERNAL_API_KEY, GPU_CONCURRENCY
from app.schemas import AgentStartRequest, InternalMessageRequest, MessageResponse, OCRResponse, STTResponse

router = APIRouter()

MAX_FILE_SIZE = 10 * 1024 * 1024
MAX_AUDIO_SIZE = 25 * 1024 * 1024
# OCR와 STT가 공유하는 GPU 동시 실행 상한이다.
_gpu_semaphore = asyncio.Semaphore(GPU_CONCURRENCY)
ALLOWED_FILE_TYPES = {"application/pdf", "image/jpeg", "image/png", "image/webp"}
ALLOWED_FILE_SUFFIXES = {".jpg", ".jpeg", ".pdf", ".png", ".webp"}
ALLOWED_AUDIO_TYPES = {
    "audio/aac",
    "audio/flac",
    "audio/mpeg",
    "audio/mp4",
    "audio/ogg",
    "audio/opus",
    "audio/wav",
    "audio/webm",
    "audio/x-m4a",
    "audio/x-wav",
}
ALLOWED_AUDIO_SUFFIXES = {".aac", ".flac", ".m4a", ".mp3", ".ogg", ".opus", ".wav", ".webm"}

@router.post(
    "/internal/agent/start",
    response_model=MessageResponse,
    tags=["AI 에이전트"],
    summary="내부 AI 에이전트 시작",
    description="""
Spring 전용 내부 API입니다. 프론트는 이 API를 직접 호출하지 말고 Spring의 `POST /api/ai/agent/start`를 호출하세요.

Spring은 `X-AI-Service-Key` 헤더에 `AI_INTERNAL_API_KEY`를 넣고, 인증된 회원의 프로필 정보를 요청 본문으로 전달합니다.
응답의 `searchDraft`, `nextQuestion`은 Spring을 거쳐 프론트에 전달되며 다음 대화 요청의 상태로 사용됩니다.
""",
    responses={401: {"description": "서비스 키가 없거나 유효하지 않음"}, 503: {"description": "서비스 키 설정 누락"}},
)
async def start_agent_session(
    request: AgentStartRequest,
    service_key: str | None = Header(
        default=None,
        alias="X-AI-Service-Key",
        description="Spring과 FastAPI에 동일하게 설정한 AI_INTERNAL_API_KEY 값",
    ),
):
    """에이전트 진입 시 첫 질문을 반환한다."""
    _verify_service_key(service_key)
    return start_agent(request)


@router.post(
    "/internal/agent/messages",
    response_model=MessageResponse,
    tags=["AI 에이전트"],
    summary="내부 AI 에이전트 대화",
    description="""
Spring 전용 내부 API입니다. 프론트는 Spring의 `POST /api/ai/agent/messages`를 호출하세요.

`context`는 Spring이 매 요청마다 인증된 회원의 최신 프로필로 조립합니다.
`searchDraft`, `lastQuestion`은 직전 에이전트 응답 값을 그대로 전달해야 대화 조건이 누적됩니다.
`nextAction`이 `SHOW_JOB_RESULTS`이면 프론트는 Spring 응답의 검색 조건으로 공고 목록 화면으로 이동합니다.
""",
    responses={401: {"description": "서비스 키가 없거나 유효하지 않음"}, 503: {"description": "서비스 키 설정 누락, LLM API 키 미설정 또는 외부 LLM 호출 실패"}},
)
async def create_message(
    request: InternalMessageRequest,
    service_key: str | None = Header(
        default=None,
        alias="X-AI-Service-Key",
        description="Spring과 FastAPI에 동일하게 설정한 AI_INTERNAL_API_KEY 값",
    ),
):
    """사용자 메시지에 대한 LLM 답변을 반환한다."""
    _verify_service_key(service_key)
    try:
        return await asyncio.to_thread(
            run_agent,
            request.message,
            request.search_draft,
            request.context,
            request.last_question,
        )
    except RuntimeError as error:
        raise HTTPException(status_code=503, detail="AI 응답을 준비하지 못했습니다.") from error


def _verify_service_key(service_key: str | None) -> None:
    """Spring 외 호출을 막기 위해 서버 간 공유 키를 검증한다."""
    if not AI_INTERNAL_API_KEY:
        raise HTTPException(status_code=503, detail="AI 내부 서비스 키가 설정되지 않았습니다.")
    if service_key is None or not secrets.compare_digest(service_key, AI_INTERNAL_API_KEY):
        raise HTTPException(status_code=401, detail="유효하지 않은 AI 내부 서비스 키입니다.")


@router.post(
    "/ocr",
    response_model=OCRResponse,
    tags=["OCR"],
    summary="자격증 이미지 또는 PDF 인식",
    description=(
        "업로드한 자격증 이미지 또는 PDF에서 자격증명을 추출합니다. "
        "지원 형식은 PDF, JPG/JPEG, PNG, WEBP이며 파일 크기는 10MB 이하여야 합니다."
    ),
    responses={
        400: {"description": "지원하지 않는 형식 또는 빈 파일"},
        413: {"description": "파일 크기 10MB 초과"},
    },
)
async def recognize_text(
    file: UploadFile = File(..., description="인식할 자격증 이미지 또는 PDF 파일"),
    crop_body: bool = Form(True, description="문서 본문 영역을 크롭한 뒤 OCR을 수행할지 여부"),
):
    """업로드한 이미지에서 텍스트를 추출한다."""
    suffix = Path(file.filename or "").suffix.lower()
    if file.content_type not in ALLOWED_FILE_TYPES or suffix not in ALLOWED_FILE_SUFFIXES:
        raise HTTPException(status_code=400, detail="PDF, JPG, PNG, WEBP 파일만 업로드할 수 있습니다.")

    temp_path: Path | None = None
    size = 0
    try:
        with NamedTemporaryFile(delete=False, suffix=suffix) as temp_file:
            temp_path = Path(temp_file.name)
            while chunk := await file.read(1024 * 1024):
                size += len(chunk)
                if size > MAX_FILE_SIZE:
                    raise HTTPException(status_code=413, detail="파일은 10MB 이하여야 합니다.")
                temp_file.write(chunk)

        if size == 0:
            raise HTTPException(status_code=400, detail="빈 파일은 업로드할 수 없습니다.")

        async with _gpu_semaphore:
            texts = await asyncio.to_thread(extract_text, temp_path, crop_body=crop_body)
        return {"certificate_names": extract_certificate_names(texts)}
    finally:
        if temp_path is not None:
            temp_path.unlink(missing_ok=True)


@router.post(
    "/stt",
    response_model=STTResponse,
    tags=["STT"],
    summary="음성 파일을 텍스트로 변환",
    description=(
        "음성 파일을 한국어 텍스트로 변환합니다. 지원 형식은 AAC, FLAC, M4A, MP3, "
        "OGG, OPUS, WAV, WEBM이며 파일 크기는 25MB 이하여야 합니다."
    ),
    responses={
        400: {"description": "지원하지 않는 형식 또는 빈 파일"},
        413: {"description": "파일 크기 25MB 초과"},
    },
)
async def recognize_speech(file: UploadFile = File(..., description="텍스트로 변환할 음성 파일")):
    """업로드한 오디오 파일을 텍스트로 변환한다."""
    suffix = Path(file.filename or "").suffix.lower()
    if file.content_type not in ALLOWED_AUDIO_TYPES or suffix not in ALLOWED_AUDIO_SUFFIXES:
        raise HTTPException(status_code=400, detail="지원하지 않는 오디오 파일 형식입니다.")

    temp_path: Path | None = None
    size = 0
    try:
        with NamedTemporaryFile(delete=False, suffix=suffix) as temp_file:
            temp_path = Path(temp_file.name)
            while chunk := await file.read(1024 * 1024):
                size += len(chunk)
                if size > MAX_AUDIO_SIZE:
                    raise HTTPException(status_code=413, detail="오디오 파일은 25MB 이하여야 합니다.")
                temp_file.write(chunk)

        if size == 0:
            raise HTTPException(status_code=400, detail="빈 파일은 업로드할 수 없습니다.")

        async with _gpu_semaphore:
            return await asyncio.to_thread(transcribe, temp_path)
    finally:
        if temp_path is not None:
            temp_path.unlink(missing_ok=True)
