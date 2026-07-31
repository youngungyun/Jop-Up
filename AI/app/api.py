import asyncio
from pathlib import Path
from tempfile import NamedTemporaryFile

from fastapi import APIRouter, File, Form, Header, HTTPException, UploadFile

from app.OCR import extract_certificate_names, extract_text
from app.STT import transcribe
from app.agent import run_agent, start_agent
from app.config import GPU_CONCURRENCY
from app.schemas import MessageRequest, MessageResponse, OCRResponse, STTResponse
from app.spring import SpringAuthenticationError, SpringProfileError, fetch_agent_context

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
    "/agent/start",
    response_model=MessageResponse,
    tags=["AI 에이전트"],
    summary="AI 에이전트 시작",
    description="Authorization 헤더의 액세스 토큰으로 Spring 모듈형 프로필을 조회하고 첫 질문과 검색 조건 초안을 반환합니다.",
    responses={401: {"description": "액세스 토큰이 없거나 유효하지 않음"}, 502: {"description": "Spring 프로필 API 호출 실패"}},
)
async def start_agent_session(authorization: str | None = Header(default=None)):
    """에이전트 진입 시 첫 질문을 반환한다."""
    context = await _load_agent_context(authorization)
    return start_agent(context)


@router.post(
    "/agent/messages",
    response_model=MessageResponse,
    tags=["AI 에이전트"],
    summary="AI 에이전트에게 질문하기",
    description="Authorization 헤더로 Spring 모듈형 프로필을 조회한 뒤 사용자 답변과 검색 초안을 반영합니다. 공고 조회는 수행하지 않습니다.",
    responses={401: {"description": "액세스 토큰이 없거나 유효하지 않음"}, 502: {"description": "Spring 프로필 API 호출 실패"}, 503: {"description": "LLM API 키 미설정, 외부 LLM 호출 실패 또는 빈 응답"}},
)
async def create_message(request: MessageRequest, authorization: str | None = Header(default=None)):
    """사용자 메시지에 대한 LLM 답변을 반환한다."""
    context = await _load_agent_context(authorization)
    try:
        return await asyncio.to_thread(
            run_agent,
            request.message,
            request.search_draft,
            context,
        )
    except RuntimeError as error:
        raise HTTPException(status_code=503, detail="AI 응답을 준비하지 못했습니다.") from error


async def _load_agent_context(authorization: str | None):
    """요청 토큰으로 Spring 프로필 컨텍스트를 조회한다."""
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Bearer 액세스 토큰이 필요합니다.")
    try:
        return await fetch_agent_context(authorization)
    except SpringAuthenticationError as error:
        raise HTTPException(status_code=401, detail="유효하지 않은 액세스 토큰입니다.") from error
    except SpringProfileError as error:
        raise HTTPException(status_code=502, detail="프로필 정보를 불러오지 못했습니다.") from error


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
