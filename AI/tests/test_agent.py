import json
from types import SimpleNamespace

from app import agent
from app.schemas import AgentContext, AgentDistrict, SearchDraft, SearchDraftExtraction


class FakeCompletions:
    def __init__(self):
        self.calls = []

    def create(self, **kwargs):
        self.calls.append(kwargs)
        return SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(
            content=json.dumps({
                "acknowledgement": "평일 오전에 식당 일을 찾으시는군요.",
                "updatedFields": ["jobKeywords", "workDate", "workTime"],
                "searchDraft": {
                    "districtName": "광주 북구",
                    "sigunguCode": "29200",
                    "jobKeywords": ["식당"],
                    "workTime": "평일 오전",
                    "workStartFrom": "2026-08-04T00:00:00",
                    "workStartTo": "2026-08-07T00:00:00",
                    "workStartTimeFrom": "06:00:00",
                    "workStartTimeTo": "12:00:00",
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
    assert response.missing_fields == ["jobKeywords", "workDate", "workTime"]
    assert response.example_answers == ["카페 서빙", "주방 보조", "매장 정리"]
    assert "주방 보조" in response.reply


def test_start_agent_includes_profile_condition_ids():
    response = agent.start_agent(AgentContext(
        verified_certification_ids=[2],
        preferred_work_condition_ids=[1, 3],
    ))

    assert response.search_draft.certification_ids == [2]
    assert response.search_draft.work_condition_ids == [1, 3]


def test_start_agent_lists_multiple_interest_districts():
    response = agent.start_agent(AgentContext(interest_districts=[
        AgentDistrict(district_name="광주광역시 북구", sigungu_code="29170"),
        AgentDistrict(district_name="광주광역시 광산구", sigungu_code="29200"),
    ]))

    assert "광주광역시 북구" in response.next_question
    assert response.search_draft.sigungu_code is None
    assert response.example_answers == ["광주광역시 북구", "광주광역시 광산구"]


def test_agent_returns_search_ready_when_required_conditions_are_collected(monkeypatch):
    completions = FakeCompletions()
    fake_client = SimpleNamespace(chat=SimpleNamespace(completions=completions))
    monkeypatch.setattr(agent, "GMS_API_KEY", "test-key")
    monkeypatch.setattr(agent, "OpenAI", lambda **_kwargs: fake_client)
    monkeypatch.setattr(
        agent,
        "get_current_kst",
        lambda: agent.datetime(2026, 8, 4, 9, 0, tzinfo=agent.KST),
    )

    response = agent.run_agent(
        "평일 오전에 식당 일을 하고 싶어요. 3일 안에 시작할 수 있으면 좋겠어요.",
        SearchDraft(district_name="광주 북구", sigungu_code="29200"),
        AgentContext(interest_districts=[AgentDistrict(district_name="광주 북구", sigungu_code="29200")]),
    )

    assert response.ready_to_search is True
    assert response.next_action == "SHOW_JOB_RESULTS"
    assert response.search_draft.work_start_from.isoformat() == "2026-08-04T00:00:00"
    assert response.search_draft.work_start_to.isoformat() == "2026-08-07T00:00:00"
    assert response.search_draft.work_start_time_from.isoformat() == "06:00:00"
    assert response.search_draft.work_start_time_to.isoformat() == "12:00:00"
    assert "현재 한국 시각" in completions.calls[0]["messages"][0]["content"]


def test_unrestricted_answer_satisfies_only_its_question():
    draft = agent._merge_draft(
        SearchDraft(
            district_name="광주 북구",
            sigungu_code="29200",
            work_start_from="2026-08-04T00:00:00",
            work_time="오전",
        ),
        SearchDraft(unrestricted_fields=["jobKeywords"]),
    )

    assert draft.job_keywords == []
    assert draft.unrestricted_fields == ["jobKeywords"]
    assert agent._missing_fields(draft) == []


def test_unrestricted_condition_clears_profile_tag_ids():
    draft = agent._merge_draft(
        SearchDraft(work_condition_ids=[1], certification_ids=[2]),
        SearchDraft(unrestricted_fields=["workConditions", "certifications"]),
    )

    assert draft.work_condition_ids == []
    assert draft.certification_ids == []


def test_unrestricted_certification_is_not_restored_by_an_unrelated_answer():
    draft = agent._merge_draft(
        SearchDraft(unrestricted_fields=["certifications"]),
        SearchDraft(certification_ids=[2]),
        updated_fields=["jobKeywords"],
    )

    assert draft.certification_ids == []
    assert draft.unrestricted_fields == ["certifications"]


def test_relative_days_within_uses_today_as_the_start():
    extraction = SearchDraftExtraction(
        acknowledgement="확인했습니다.",
        updated_fields=["workDate"],
        search_draft=SearchDraft(
            work_start_from="2026-08-07T00:00:00",
            work_start_to="2026-08-10T00:00:00",
        ),
    )

    result = agent._normalize_relative_work_date(
        extraction,
        "3일 이내에 시작할 수 있는 일이면 좋겠어요.",
        agent.datetime(2026, 8, 4, 9, 0, tzinfo=agent.KST),
    )

    assert result.search_draft.work_start_from.isoformat() == "2026-08-04T00:00:00"
    assert result.search_draft.work_start_to.isoformat() == "2026-08-07T00:00:00"


def test_unrestricted_time_clears_time_range():
    draft = agent._merge_draft(
        SearchDraft(
            work_time="오전",
            work_start_time_from="06:00:00",
            work_start_time_to="12:00:00",
        ),
        SearchDraft(unrestricted_fields=["workTime"]),
    )

    assert draft.work_time is None
    assert draft.work_start_time_from is None
    assert draft.work_start_time_to is None
