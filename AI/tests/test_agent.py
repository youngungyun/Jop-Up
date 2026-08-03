import json
from types import SimpleNamespace

from app import agent
from app.schemas import AgentContext, AgentDistrict, SearchDraft


class FakeCompletions:
    def __init__(self):
        self.calls = []

    def create(self, **kwargs):
        self.calls.append(kwargs)
        return SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(
            content=json.dumps({
                "acknowledgement": "평일 오전에 식당 일을 찾으시는군요.",
                "searchDraft": {
                    "districtName": "광주 북구",
                    "sigunguCode": "29200",
                    "jobKeywords": ["식당"],
                    "workTime": "평일 오전",
                    "workStartWithinDays": 3,
                    "preferredConditions": [],
                },
            }, ensure_ascii=False),
        ))])


def test_get_current_kst_uses_korea_timezone():
    assert agent.get_current_kst().utcoffset().total_seconds() == 9 * 60 * 60


def test_start_agent_uses_interest_district_and_experience():
    response = agent.start_agent(AgentContext(
        interest_districts=[AgentDistrict(district_name="광주 북구", sigungu_code="29200")],
        experience_keywords=["주방 보조"],
    ))

    assert response.search_draft.sigungu_code == "29200"
    assert response.missing_fields == ["jobKeywords", "workTime"]
    assert "주방 보조" in response.reply


def test_start_agent_lists_multiple_interest_districts():
    response = agent.start_agent(AgentContext(interest_districts=[
        AgentDistrict(district_name="광주광역시 북구", sigungu_code="29170"),
        AgentDistrict(district_name="광주광역시 광산구", sigungu_code="29200"),
    ]))

    assert "광주광역시 북구" in response.next_question
    assert response.search_draft.sigungu_code is None


def test_agent_returns_search_ready_when_required_conditions_are_collected(monkeypatch):
    completions = FakeCompletions()
    fake_client = SimpleNamespace(chat=SimpleNamespace(completions=completions))
    monkeypatch.setattr(agent, "GMS_API_KEY", "test-key")
    monkeypatch.setattr(agent, "OpenAI", lambda **_kwargs: fake_client)

    response = agent.run_agent(
        "평일 오전에 식당 일을 하고 싶어요. 3일 안에 시작할 수 있으면 좋겠어요.",
        SearchDraft(district_name="광주 북구", sigungu_code="29200"),
        AgentContext(interest_districts=[AgentDistrict(district_name="광주 북구", sigungu_code="29200")]),
    )

    assert response.ready_to_search is True
    assert response.next_action == "SHOW_JOB_RESULTS"
    assert response.search_draft.work_start_within_days == 3
    assert "현재 한국 시각" in completions.calls[0]["messages"][0]["content"]


def test_unrestricted_answer_satisfies_only_its_question():
    draft = agent._merge_draft(
        SearchDraft(district_name="광주 북구", sigungu_code="29200", work_time="오전"),
        SearchDraft(unrestricted_fields=["jobKeywords"]),
    )

    assert draft.job_keywords == []
    assert draft.unrestricted_fields == ["jobKeywords"]
    assert agent._missing_fields(draft) == []
