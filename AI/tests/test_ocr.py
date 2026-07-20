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

    assert OCR.extract_text(image_path) == [
        {"page": 1, "text": "국가기술자격", "confidence": 0.99}
    ]
