import asyncio
from pathlib import Path
from tempfile import NamedTemporaryFile

from fastapi import APIRouter, File, Form, HTTPException, UploadFile

from app.OCR import extract_certificate_names, extract_text
from app.STT import transcribe
from app.agent_api import router as agent_router
from app.config import GPU_CONCURRENCY
from app.schemas import OCRResponse, STTResponse

router = APIRouter()
router.include_router(agent_router)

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
