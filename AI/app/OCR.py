"""PDF 텍스트를 우선 추출하고, 없으면 한국어 OCR을 수행하는 모듈."""

from __future__ import annotations

import argparse
import threading
from pathlib import Path

import cv2
from paddleocr import PaddleOCR
from pypdf import PdfReader


PDF_PATH = Path(__file__).parent.parent / "image" / "adsp자격증.pdf"
# ponytail: 고정 5% 여백 제거; 촬영 각도가 큰 경우 문서 윤곽선 검출로 교체한다.
BODY_CROP_MARGIN = 0.05
CERTIFICATE_SUFFIXES = (
    "산업기사",
    "기술사",
    "기능장",
    "기능사",
    "관리사",
    "조리사",
    "상담사",
    "지도사",
    "전문가",
    "개발자",
    "기사",
    "1급",
    "2급",
    "3급",
)
CERTIFICATE_LABELS = ("종목및등급", "자격종목", "자격증명", "자격명", "종목명", "취득당시")
DRIVING_LICENSE_ALIASES = (
    ("제1종특수면허대형견인차", "제1종 특수면허(대형견인차)"),
    ("1종특수대형견인차", "제1종 특수면허(대형견인차)"),
    ("제1종특수면허소형견인차", "제1종 특수면허(소형견인차)"),
    ("1종특수소형견인차", "제1종 특수면허(소형견인차)"),
    ("제1종특수면허구난차", "제1종 특수면허(구난차)"),
    ("1종특수구난차", "제1종 특수면허(구난차)"),
    ("제1종대형면허", "제1종 대형면허"),
    ("1종대형", "제1종 대형면허"),
    ("제1종보통면허", "제1종 보통면허"),
    ("1종보통", "제1종 보통면허"),
    ("제2종보통면허", "제2종 보통면허"),
    ("2종보통", "제2종 보통면허"),
    ("제2종소형면허", "제2종 소형면허"),
    ("2종소형", "제2종 소형면허"),
    ("원동기장치자전거면허", "원동기장치자전거면허"),
    ("원동기장치자전거", "원동기장치자전거면허"),
    ("화물운송종사자격", "화물운송종사자격"),
    ("버스운전자격", "버스운전자격"),
    ("택시운전자격", "택시운전자격"),
    ("저상버스운전자격", "저상버스운전자격"),
)
ocr: PaddleOCR | None = None
_ocr_lock = threading.Lock()


def _get_ocr() -> PaddleOCR:
    """텍스트 추출에 실패한 경우에만 OCR 모델을 불러온다."""
    global ocr
    if ocr is None:
        with _ocr_lock:
            if ocr is None:
                ocr = PaddleOCR(
                    text_detection_model_name="PP-OCRv5_server_det",
                    text_recognition_model_name="korean_PP-OCRv5_mobile_rec",
                    text_det_limit_side_len=1536,
                    use_textline_orientation=True,
                    device="gpu:0",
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


def _crop_body(path: Path):
    """이미지 가장자리의 장식과 테두리를 제외한 본문 영역을 반환한다."""
    image = cv2.imread(str(path))
    if image is None:
        raise ValueError(f"이미지를 읽을 수 없습니다: {path}")

    height, width = image.shape[:2]
    margin_x = int(width * BODY_CROP_MARGIN)
    margin_y = int(height * BODY_CROP_MARGIN)
    return image[margin_y : height - margin_y, margin_x : width - margin_x]


def extract_certificate_names(texts: list[dict[str, float | int | str]]) -> list[str]:
    """OCR 결과에서 지원하는 자격증명만 표준 이름으로 반환한다."""
    names = []
    for item in texts:
        text = "".join(str(item["text"]).split())
        for label in CERTIFICATE_LABELS:
            if text.startswith(label):
                text = text.removeprefix(label).lstrip(":-")
                break
        if text.endswith(CERTIFICATE_SUFFIXES):
            names.append(text)

    names.extend(_extract_driving_license_names(texts))

    refined_names = []
    for name in names:
        shared_names = [
            _common_suffix(name, other)
            for other in names
            if other != name
        ]
        shared_names = [
            shared_name
            for shared_name in shared_names
            if shared_name.endswith(CERTIFICATE_SUFFIXES)
            and len(shared_name) > max(len(suffix) for suffix in CERTIFICATE_SUFFIXES)
        ]
        refined_names.append(max(shared_names, key=len) if shared_names else name)
    return list(dict.fromkeys(refined_names))


def _extract_driving_license_names(texts: list[dict[str, float | int | str]]) -> list[str]:
    """운전면허증의 종별 표기를 서비스의 표준 자격증명으로 변환한다."""
    document_text = _normalize_certificate_text("".join(str(item["text"]) for item in texts))
    matches = [(alias, name) for alias, name in DRIVING_LICENSE_ALIASES if alias in document_text]
    return [
        name
        for alias, name in matches
        if not any(alias != other_alias and alias in other_alias for other_alias, _ in matches)
    ]


def _normalize_certificate_text(text: str) -> str:
    """OCR 표기 차이를 줄이기 위해 공백과 괄호를 제거한다."""
    return "".join(text.split()).replace("(", "").replace(")", "")


def _common_suffix(left: str, right: str) -> str:
    """두 문자열의 가장 긴 공통 접미사를 반환한다."""
    length = 0
    for left_char, right_char in zip(reversed(left), reversed(right)):
        if left_char != right_char:
            break
        length += 1
    return left[-length:] if length else ""


def extract_text(
    source_path: str | Path, crop_body: bool = True
) -> list[dict[str, float | int | str]]:
    """PDF 텍스트를 우선 추출하고, 비어 있으면 OCR 결과를 반환한다."""
    path = Path(source_path)
    if not path.is_file():
        raise FileNotFoundError(f"파일을 찾을 수 없습니다: {path}")

    if path.suffix.lower() == ".pdf" and (pdf_text := _extract_pdf_text(path)):
        return pdf_text

    ocr_input = _crop_body(path) if crop_body and path.suffix.lower() != ".pdf" else str(path)
    return [
        {"page": (result["page_index"] or 0) + 1, "text": text, "confidence": float(score)}
        for result in _get_ocr().predict(ocr_input)
        for text, score in zip(result["rec_texts"], result["rec_scores"])
    ]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="PDF 또는 이미지에서 한국어 텍스트를 추출합니다.")
    parser.add_argument("source_path", nargs="?", default=PDF_PATH)
    args = parser.parse_args()

    for item in extract_text(args.source_path):
        print(f"[{item['page']}쪽] {item['text']}")
