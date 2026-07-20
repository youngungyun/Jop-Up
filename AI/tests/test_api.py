from fastapi.testclient import TestClient

from app import api
from app.main import app


def test_image_upload_returns_ocr_text(monkeypatch):
    monkeypatch.setattr(
        api,
        "extract_text",
        lambda *_args, **_kwargs: [{"page": 1, "text": "국가기술자격", "confidence": 0.99}],
    )

    response = TestClient(app).post(
        "/api/ocr",
        files={"file": ("certificate.png", b"image", "image/png")},
    )

    assert response.status_code == 200
    assert response.json()["certificate_names"] == []


def test_pdf_upload_is_allowed(monkeypatch):
    monkeypatch.setattr(api, "extract_text", lambda *_args, **_kwargs: [])

    response = TestClient(app).post(
        "/api/ocr",
        files={"file": ("certificate.pdf", b"%PDF", "application/pdf")},
    )

    assert response.status_code == 200
