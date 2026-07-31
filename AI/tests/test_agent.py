import json
from types import SimpleNamespace

from app import agent


class FakeCompletions:
    def __init__(self):
        self.calls = []
        self.responses = [
            SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(
                content=None,
                tool_calls=[SimpleNamespace(
                    id="tool-1",
                    function=SimpleNamespace(
                        name="search_job_posts",
                        arguments="{}",
                    ),
                )],
            ))]),
            SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(
                content="광주 북구 공고 1건을 찾았습니다.",
                tool_calls=None,
            ))]),
        ]

    def create(self, **kwargs):
        self.calls.append(kwargs)
        return self.responses.pop(0)


def test_agent_returns_reply_after_job_search_tool_call(monkeypatch):
    completions = FakeCompletions()
    fake_client = SimpleNamespace(chat=SimpleNamespace(completions=completions))
    monkeypatch.setattr(agent, "GMS_API_KEY", "test-key")
    monkeypatch.setattr(agent, "OpenAI", lambda **_kwargs: fake_client)
    monkeypatch.setattr(agent, "get_job_posts", lambda _code: [{"id": 1, "title": "주방 보조"}])

    reply = agent.run_agent(
        "광주 북구 일자리를 찾아줘",
        "29200",
        "검증 자격증: 정보처리기사",
        "사용자는 단기 식당 일을 찾고 있습니다.",
    )

    assert reply == "광주 북구 공고 1건을 찾았습니다."
    tool_message = completions.calls[1]["messages"][-1]
    assert tool_message["role"] == "tool"
    assert json.loads(tool_message["content"]) == {"job_posts": [{"id": 1, "title": "주방 보조"}]}
    assert "사용자 시군구 코드: 29200" in completions.calls[0]["messages"][0]["content"]
