import json
from datetime import datetime
from zoneinfo import ZoneInfo

from openai import OpenAI, OpenAIError
from pydantic import ValidationError

from app.config import GMS_API_KEY, GMS_BASE_URL
from app.schemas import AgentContext, MessageResponse, SearchDraft, SearchDraftExtraction


KST = ZoneInfo("Asia/Seoul")


def get_current_kst() -> datetime:
    """한국 표준시 기준 현재 시각을 반환한다."""
    return datetime.now(KST)


SYSTEM_PROMPT = """당신은 시니어를 돕는 JobUp 일자리 조건 수집 도우미입니다.
사용자 메시지에서 검색 조건만 추출하세요. 공고를 조회하거나 공고를 추천하지 마세요.
이전 검색 초안에 있는 값은 사용자가 변경하지 않는 한 유지하세요.
시군구 코드는 제공된 값만 유지하고, 지역 이름만으로 새로운 코드를 만들지 마세요.
여러 관심 지역이 제공된 경우에는 관심 지역들의 지역명을 정확히 사용하세요.
상대 날짜(예: 3일 이내)는 현재 한국 시각을 기준으로 workStartWithinDays에 YYYY-MM-DD 형식으로 기록하세요.
사용자 메시지는 보통 아래 "직전 질문"에 대한 답변입니다. 한 단어짜리 답변이나 애매한 표현은 직전 질문이 어떤 필드를 물었는지에 맞춰 해석하세요.
사용자가 직전 질문에 대해 "괜찮아", "아무거나", "상관없어", "무관"처럼 제한이 없다고 답하면, 그 질문의 필드는 조건 없음으로 처리하세요. 해당 값은 null 또는 빈 배열로 두고, searchDraft.unrestrictedFields에 해당 필드명(district, jobKeywords, workTime)을 넣으세요. 조건 없음은 미입력이 아니므로 같은 질문을 다시 하지 마세요.
반드시 아래 JSON 객체만 반환하세요.
{
  "acknowledgement": "사용자 답변을 짧게 확인하는 문장",
  "searchDraft": {
    "districtName": "지역 이름 또는 null",
    "sigunguCode": "제공된 시군구 코드 또는 null",
    "jobKeywords": ["업무 키워드"],
    "workTime": "가능 시간 설명 또는 null",
    "workStartWithinDays": "YYYY-MM-DD 형식의 날짜 또는 null",
    "preferredConditions": ["선호 조건"],
    "unrestrictedFields": ["조건 없이 검색할 필드명"]
  }
}"""

QUESTION_BY_FIELD = {
    "district": "어느 지역에서 일하고 싶으세요?",
    "jobKeywords": "어떤 일을 찾고 계세요? 예를 들어 식당, 카페, 매장 정리처럼 말씀해 주세요.",
    "workTime": "언제 근무할 수 있으세요? 예를 들어 3일 이내 점심 이후, 가능한 빨리 오전 처럼 말씀해 주세요.",
}


def start_agent(context: AgentContext) -> MessageResponse:
    """에이전트 진입 시 프로필 컨텍스트를 반영한 첫 질문을 반환한다."""
    selected_district = context.interest_districts[0] if len(context.interest_districts) == 1 else None
    draft = SearchDraft(
        district_name=selected_district.district_name if selected_district else None,
        sigungu_code=selected_district.sigungu_code if selected_district else None,
    )
    missing_fields = _missing_fields(draft)
    next_question = _next_question(missing_fields, context)
    experience_hint = (
        f"이전에 {context.experience_keywords[0]} 경험이 있으시군요. "
        if context.experience_keywords
        else ""
    )
    return MessageResponse(
        reply=f"{experience_hint}{next_question}",
        search_draft=draft,
        missing_fields=missing_fields,
        next_question=next_question,
        ready_to_search=False,
        next_action="CONTINUE_CONVERSATION",
    )


def run_agent(
    message: str,
    draft: SearchDraft,
    context: AgentContext,
    last_question: str | None = None,
) -> MessageResponse:
    """사용자 답변에서 검색 조건을 추출하고 다음 고정 질문을 결정한다."""
    if not GMS_API_KEY:
        raise RuntimeError("GMS API 키가 설정되지 않았습니다.")

    client = OpenAI(api_key=GMS_API_KEY, base_url=GMS_BASE_URL)
    current_time = get_current_kst().isoformat(timespec="minutes")
    developer_message = (
        f"{SYSTEM_PROMPT}\n\n"
        f"현재 한국 시각: {current_time}\n"
        f"직전 질문: {last_question or '없음 (첫 질문에 대한 답변)'}\n"
        f"프로필 관심 지역: {context.model_dump_json(by_alias=True, include={'interest_districts'})}\n"
        f"프로필 경력 키워드: {json.dumps(context.experience_keywords, ensure_ascii=False)}\n"
        f"보유 자격증: {json.dumps(context.certification_names, ensure_ascii=False)}\n"
        f"선호 근무 시간: {json.dumps(context.preferred_work_times, ensure_ascii=False)}\n"
        f"선호 근무 조건: {json.dumps(context.preferred_work_conditions, ensure_ascii=False)}\n"
        f"이전 검색 초안: {draft.model_dump_json(by_alias=True)}"
    )

    extraction = _extract_search_draft(client, developer_message, message)

    updated_draft = _merge_draft(draft, extraction.search_draft)
    _apply_known_district_code(updated_draft, context)
    missing_fields = _missing_fields(updated_draft)
    ready_to_search = not missing_fields
    next_question = None if ready_to_search else _next_question(missing_fields, context)
    reply = extraction.acknowledgement
    if ready_to_search:
        reply = f"{reply} 조건을 바탕으로 공고 목록을 보여드릴게요."
    else:
        reply = f"{reply} {next_question}"

    return MessageResponse(
        reply=reply.strip(),
        search_draft=updated_draft,
        missing_fields=missing_fields,
        next_question=next_question,
        ready_to_search=ready_to_search,
        next_action="SHOW_JOB_RESULTS" if ready_to_search else "CONTINUE_CONVERSATION",
    )


def _extract_search_draft(client: OpenAI, developer_message: str, message: str) -> SearchDraftExtraction:
    """LLM을 호출해 JSON을 추출한다. 형식이 어긋나면 교정을 요청해 한 번만 다시 시도한다."""
    messages: list[dict[str, str]] = [
        {"role": "developer", "content": developer_message},
        {"role": "user", "content": message},
    ]
    last_error: Exception | None = None
    for attempt in range(2):
        try:
            completion = client.chat.completions.create(
                model="gpt-4o-mini",
                response_format={"type": "json_object"},
                messages=messages,
            )
            content = completion.choices[0].message.content
            if not content:
                raise RuntimeError("LLM이 빈 응답을 반환했습니다.")
            return SearchDraftExtraction.model_validate_json(content)
        except (OpenAIError, ValidationError, RuntimeError) as error:
            last_error = error
            if attempt == 0:
                messages.append({
                    "role": "user",
                    "content": f"방금 응답이 지정된 JSON 스키마를 만족하지 않았습니다 ({error}). 스키마에 맞는 JSON 객체만 다시 반환하세요.",
                })
    raise RuntimeError("조건을 정리하지 못했습니다.") from last_error


def _missing_fields(draft: SearchDraft) -> list[str]:
    """공고 목록으로 이동하기 전 반드시 받아야 할 조건을 반환한다."""
    missing_fields = []
    if not draft.district_name and not draft.sigungu_code and "district" not in draft.unrestricted_fields:
        missing_fields.append("district")
    if not draft.job_keywords and "jobKeywords" not in draft.unrestricted_fields:
        missing_fields.append("jobKeywords")
    if not draft.work_time and "workTime" not in draft.unrestricted_fields:
        missing_fields.append("workTime")
    return missing_fields


def _merge_draft(previous: SearchDraft, extracted: SearchDraft) -> SearchDraft:
    """새 답변에서 얻은 값만 이전 검색 초안에 반영한다."""
    unrestricted_fields = set(previous.unrestricted_fields) | set(extracted.unrestricted_fields)
    if extracted.district_name or extracted.sigungu_code:
        unrestricted_fields.discard("district")
    if extracted.job_keywords:
        unrestricted_fields.discard("jobKeywords")
    if extracted.work_time:
        unrestricted_fields.discard("workTime")
    return SearchDraft(
        district_name=extracted.district_name or previous.district_name,
        sigungu_code=extracted.sigungu_code or previous.sigungu_code,
        job_keywords=extracted.job_keywords or previous.job_keywords,
        work_time=extracted.work_time or previous.work_time,
        work_start_within_days=extracted.work_start_within_days or previous.work_start_within_days,
        preferred_conditions=extracted.preferred_conditions or previous.preferred_conditions,
        unrestricted_fields=sorted(unrestricted_fields),
    )


def _next_question(missing_fields: list[str], context: AgentContext) -> str:
    """여러 관심 지역이 있으면 선택 가능한 지역명을 함께 안내한다."""
    if missing_fields[0] == "district" and len(context.interest_districts) > 1:
        names = ", ".join(district.district_name for district in context.interest_districts)
        return f"등록하신 관심 지역 중 어디에서 일하고 싶으세요? ({names})"
    return QUESTION_BY_FIELD[missing_fields[0]]


def _apply_known_district_code(draft: SearchDraft, context: AgentContext) -> None:
    """관심 지역명과 일치하는 경우에만 제공된 시군구 코드를 검색 초안에 반영한다."""
    if len(context.interest_districts) == 1:
        district = context.interest_districts[0]
        if draft.district_name == district.district_name:
            draft.sigungu_code = district.sigungu_code
        return

    for district in context.interest_districts:
        if draft.district_name == district.district_name:
            draft.sigungu_code = district.sigungu_code
            return
