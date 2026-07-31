from fastapi.testclient import TestClient

from app import api
from app.main import app


def test_message_returns_llm_reply(monkeypatch):
    monkeypatch.setattr(api, "run_agent", lambda message, *_args: f"답변: {message}")

    response = TestClient(app).post(
        "/api/agent/messages",
        json={
            "message": "일자리를 찾아줘",
            "sigunguCode": "29200",
            "profileSummary": "기본 지역: 광주 북구",
            "conversationSummary": "단기 일자리를 찾는 중",
        },
    )

    assert response.status_code == 200
    assert response.json() == {"reply": "답변: 일자리를 찾아줘"}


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


def test_audio_upload_returns_transcription(monkeypatch):
    monkeypatch.setattr(api, "transcribe", lambda _: {"language": "ko", "text": "안녕하세요"})

    response = TestClient(app).post(
        "/api/stt",
        files={"file": ("voice.wav", b"audio", "audio/wav")},
    )

    assert response.status_code == 200
    assert response.json() == {"language": "ko", "text": "안녕하세요"}


def test_opus_audio_upload_is_allowed(monkeypatch):
    monkeypatch.setattr(api, "transcribe", lambda _: {"language": "ko", "text": "테스트"})

    response = TestClient(app).post(
        "/api/stt",
        files={"file": ("voice.opus", b"audio", "audio/opus")},
    )

    assert response.status_code == 200
