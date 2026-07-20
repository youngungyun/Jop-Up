"""PDF 텍스트를 우선 추출하고, 없으면 한국어 OCR을 수행하는 모듈."""

from __future__ import annotations

import argparse
from pathlib import Path

from paddleocr import PaddleOCR
from pypdf import PdfReader


PDF_PATH = Path(__file__).parent.parent / "image" / "adsp자격증.pdf"
ocr: PaddleOCR | None = None


def _get_ocr() -> PaddleOCR:
    """텍스트 추출에 실패한 경우에만 OCR 모델을 불러온다."""
    global ocr
    if ocr is None:
        ocr = PaddleOCR(
            text_detection_model_name="PP-OCRv5_server_det",
            text_recognition_model_name="korean_PP-OCRv5_mobile_rec",
            text_det_limit_side_len=1536,
            enable_mkldnn=False,
            device="gpu:0"
        )
    return ocr


def _extract_pdf_text(path: Path) -> list[dict[str, float | int | str]]:
    """PDF의 내장 텍스트를 페이지별로 추출한다."""
    return [
        {"page": page_number, "text": line, "confidence": 1.0}
        for page_number, page in enumerate(PdfReader(path).pages, start=1)
        for line in (page.extract_text() or "").splitlines()
        if line.strip()
    ]


def extract_text(source_path: str | Path) -> list[dict[str, float | int | str]]:
    """PDF 텍스트를 우선 추출하고, 비어 있으면 OCR 결과를 반환한다."""
    path = Path(source_path)
    if not path.is_file():
        raise FileNotFoundError(f"파일을 찾을 수 없습니다: {path}")

    if path.suffix.lower() == ".pdf" and (pdf_text := _extract_pdf_text(path)):
        return pdf_text

    return [
        {"page": (result["page_index"] or 0) + 1, "text": text, "confidence": float(score)}
        for result in _get_ocr().predict(str(path))
        for text, score in zip(result["rec_texts"], result["rec_scores"])
    ]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="PDF 또는 이미지에서 한국어 텍스트를 추출합니다.")
    parser.add_argument("source_path", nargs="?", default=PDF_PATH)
    args = parser.parse_args()

    for item in extract_text(args.source_path):
        print(f"[{item['page']}쪽] {item['text']}")
