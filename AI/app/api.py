from pathlib import Path
from tempfile import NamedTemporaryFile

from fastapi import APIRouter, File, Form, HTTPException, UploadFile

from app.OCR import extract_certificate_names, extract_text
from app.schemas import OCRResponse

router = APIRouter()

MAX_FILE_SIZE = 10 * 1024 * 1024
ALLOWED_FILE_TYPES = {"application/pdf", "image/jpeg", "image/png", "image/webp"}
ALLOWED_FILE_SUFFIXES = {".jpg", ".jpeg", ".pdf", ".png", ".webp"}

@router.get("/agent/messages")
def get_messages():
    return {"messages": []}


@router.post("/ocr", response_model=OCRResponse)
def recognize_text(file: UploadFile = File(...), crop_body: bool = Form(True)):
    """업로드한 이미지에서 텍스트를 추출한다."""
    suffix = Path(file.filename or "").suffix.lower()
    if file.content_type not in ALLOWED_FILE_TYPES or suffix not in ALLOWED_FILE_SUFFIXES:
        raise HTTPException(status_code=400, detail="PDF, JPG, PNG, WEBP 파일만 업로드할 수 있습니다.")

    temp_path: Path | None = None
    size = 0
    try:
        with NamedTemporaryFile(delete=False, suffix=suffix) as temp_file:
            temp_path = Path(temp_file.name)
            while chunk := file.file.read(1024 * 1024):
                size += len(chunk)
                if size > MAX_FILE_SIZE:
                    raise HTTPException(status_code=413, detail="파일은 10MB 이하여야 합니다.")
                temp_file.write(chunk)

        if size == 0:
            raise HTTPException(status_code=400, detail="빈 파일은 업로드할 수 없습니다.")

        texts = extract_text(temp_path, crop_body=crop_body)
        return {"certificate_names": extract_certificate_names(texts)}
    finally:
        if temp_path is not None:
            temp_path.unlink(missing_ok=True)
