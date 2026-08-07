from fastapi.testclient import TestClient

from app import agent_api
from app.agent_main import app


def test_agent_only_app_exposes_health_and_agent_routes_only():
    client = TestClient(app)

    assert client.get("/health").json() == {"status": "ok"}
    paths = client.get("/openapi.json").json()["paths"]
    assert "/api/internal/agent/start" in paths
    assert "/api/internal/agent/messages" in paths
    assert "/api/ocr" not in paths
    assert "/api/stt" not in paths


def test_agent_only_app_requires_the_internal_service_key(monkeypatch):
    monkeypatch.setattr(agent_api, "AI_INTERNAL_API_KEY", "test-key")

    response = TestClient(app).post(
        "/api/internal/agent/start",
        json={},
        headers={"X-AI-Service-Key": "wrong-key"},
    )

    assert response.status_code == 401
