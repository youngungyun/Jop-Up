from fastapi.testclient import TestClient

from app import agent_api, api
from app.main import app
from app.schemas import AgentContext, MessageResponse, SearchDraft


def test_message_returns_llm_reply(monkeypatch):
    monkeypatch.setattr(agent_api, "AI_INTERNAL_API_KEY", "test-key")
    monkeypatch.setattr(
        agent_api,
        "run_agent",
        lambda *_args: MessageResponse(
            reply="근무 가능한 시간대를 알려주세요.",
            search_draft=SearchDraft(sigungu_code="29200"),
            missing_fields=["jobKeywords", "workTime"],
            next_question="어떤 일을 찾고 계세요?",
            example_answers=["카페 서빙"],
            ready_to_search=False,
            next_action="CONTINUE_CONVERSATION",
        ),
    )

    response = TestClient(app).post(
        "/api/internal/agent/messages",
        json={
            "message": "광주 북구에서 일자리를 찾아줘",
            "searchDraft": {"sigunguCode": "29200"},
            "context": {},
        },
        headers={"X-AI-Service-Key": "test-key"},
    )

    assert response.status_code == 200
    assert response.json()["nextAction"] == "CONTINUE_CONVERSATION"


def test_agent_start_uses_spring_profile(monkeypatch):
    monkeypatch.setattr(agent_api, "AI_INTERNAL_API_KEY", "test-key")

    response = TestClient(app).post(
        "/api/internal/agent/start",
        json={"experienceKeywords": ["주방 보조"]},
        headers={"X-AI-Service-Key": "test-key"},
    )

    assert response.status_code == 200
    assert response.json()["nextQuestion"] == "어느 지역에서 일하고 싶으세요?"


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
