from app import spring


class FakeResponse:
    def raise_for_status(self):
        return None

    def json(self):
        return [{"id": 1, "title": "주방 보조", "pay": 100000, "unneeded": "제외"}]


def test_get_job_posts_returns_only_agent_fields(monkeypatch):
    monkeypatch.setattr(spring.httpx, "get", lambda *_args, **_kwargs: FakeResponse())

    result = spring.get_job_posts("29200")

    assert result == [{
        "id": 1,
        "title": "주방 보조",
        "workStartAt": None,
        "workEndAt": None,
        "pay": 100000,
        "addressBase": None,
        "sigungu": None,
        "remainingCount": None,
        "applicationDeadline": None,
    }]
