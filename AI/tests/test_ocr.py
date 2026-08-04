from app import OCR


class FakePage:
    def extract_text(self):
        return "국가기술자격\n취득사항확인서"


class FakeReader:
    pages = [FakePage()]


def test_pdf_text_is_used_before_ocr(tmp_path, monkeypatch):
    pdf_path = tmp_path / "certificate.pdf"
    pdf_path.write_bytes(b"%PDF")
    monkeypatch.setattr(OCR, "PdfReader", lambda _: FakeReader())
    monkeypatch.setattr(OCR, "_get_ocr", lambda: (_ for _ in ()).throw(AssertionError()))

    assert OCR.extract_text(pdf_path) == [
        {"page": 1, "text": "국가기술자격", "confidence": 1.0},
        {"page": 1, "text": "취득사항확인서", "confidence": 1.0},
    ]


def test_image_without_page_index_is_first_page(tmp_path, monkeypatch):
    class FakeOCR:
        def predict(self, _):
            return [{"page_index": None, "rec_texts": ["국가기술자격"], "rec_scores": [0.99]}]

    image_path = tmp_path / "certificate.png"
    image_path.write_bytes(b"image")
    monkeypatch.setattr(OCR, "ocr", FakeOCR())

    assert OCR.extract_text(image_path, crop_body=False) == [
        {"page": 1, "text": "국가기술자격", "confidence": 0.99}
    ]


def test_image_body_crop_is_used_before_ocr(tmp_path, monkeypatch):
    class FakeOCR:
        def __init__(self):
            self.input = None

        def predict(self, input):
            self.input = input
            return [{"page_index": None, "rec_texts": [], "rec_scores": []}]

    image_path = tmp_path / "certificate.png"
    image_path.write_bytes(b"image")
    fake_ocr = FakeOCR()
    monkeypatch.setattr(OCR, "ocr", fake_ocr)
    monkeypatch.setattr(OCR, "_crop_body", lambda _: "cropped-image")

    OCR.extract_text(image_path)

    assert fake_ocr.input == "cropped-image"


def test_certificate_names_are_extracted_by_suffix():
    texts = [
        {"page": 1, "text": "자격종목 정보처리기사", "confidence": 0.99},
        {"page": 1, "text": "국가기술자격", "confidence": 0.99},
        {"page": 1, "text": "데이터분석준전문가", "confidence": 0.99},
    ]

    assert OCR.extract_certificate_names(texts) == ["정보처리기사", "데이터분석준전문가"]


def test_certificate_name_uses_repeated_text_suffix():
    texts = [
        {"page": 1, "text": "종목및등급:데이터분석준전문가", "confidence": 0.99},
        {"page": 1, "text": "서시행한국가공인데이터분석준전문가", "confidence": 0.99},
    ]

    assert OCR.extract_certificate_names(texts) == ["데이터분석준전문가"]


def test_driving_license_type_is_returned_as_the_supported_certificate_name():
    texts = [
        {"page": 1, "text": "자동차운전면허증", "confidence": 0.99},
        {"page": 1, "text": "종별 1종 보통", "confidence": 0.99},
        {"page": 1, "text": "면허번호 11-12-123456-78", "confidence": 0.99},
    ]

    assert OCR.extract_certificate_names(texts) == ["제1종 보통면허"]


def test_driving_license_with_parenthesized_type_is_returned():
    texts = [
        {"page": 1, "text": "1종 특수(대형견인차)", "confidence": 0.99},
    ]

    assert OCR.extract_certificate_names(texts) == ["제1종 특수면허(대형견인차)"]


def test_low_floor_bus_license_does_not_also_match_bus_license():
    texts = [
        {"page": 1, "text": "저상버스운전자격", "confidence": 0.99},
    ]

    assert OCR.extract_certificate_names(texts) == ["저상버스운전자격"]
