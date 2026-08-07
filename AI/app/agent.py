import json
import re
from datetime import datetime, time, timedelta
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
상대 날짜(예: 3일 이내)는 현재 한국 시각을 기준으로 절대 날짜·시간 범위로 변환하세요.
workStartFrom은 포함, workStartTo는 제외 기준입니다. 날짜 단위 요청은 시작일 00:00:00부터 종료일 다음 날 00:00:00 미만으로 기록하세요.
"N일 이내", "N일 안"은 오늘부터 N일 뒤 00:00:00 미만의 범위입니다. 예를 들어 현재가 2026-08-04일 때 "3일 이내"는 workStartFrom="2026-08-04T00:00:00", workStartTo="2026-08-07T00:00:00"입니다.
예를 들어 현재가 2026-08-04일 때 "3일 후부터 5일 후 사이"는 workStartFrom="2026-08-07T00:00:00", workStartTo="2026-08-10T00:00:00"입니다.
시간대는 workStartTimeFrom, workStartTimeTo에 HH:MM:SS 형식으로 기록하세요. 오전은 06:00:00~12:00:00, 오후는 12:00:00~18:00:00, 저녁은 18:00:00~23:59:59, 새벽은 00:00:00~06:00:00으로 변환하세요.
사용자 메시지는 보통 아래 "직전 질문"에 대한 답변입니다. 한 단어짜리 답변이나 애매한 표현은 직전 질문이 어떤 필드를 물었는지에 맞춰 해석하세요.
사용자가 직전 질문에 대해 "괜찮아", "아무거나", "상관없어", "무관"처럼 제한이 없다고 답하면, 그 질문의 필드는 조건 없음으로 처리하세요. 해당 값은 null 또는 빈 배열로 두고, searchDraft.unrestrictedFields에 해당 필드명(district, jobKeywords, workDate, workTime)을 넣으세요. 조건 없음은 미입력이 아니므로 같은 질문을 다시 하지 마세요.
사용자가 근무 조건 또는 자격증 조건이 무관하다고 말하면 searchDraft.unrestrictedFields에 각각 workConditions 또는 certifications를 넣고, 해당 ID 목록은 빈 배열로 두세요.
updatedFields에는 district, jobKeywords, workDate, workTime, workConditions, certifications 중 이번 사용자 메시지에서 실제로 언급하거나 변경한 필드명만 넣으세요. searchDraft 안의 세부 필드명(workStartFrom, workStartTimeFrom, workConditionIds 등)은 넣지 말고, 날짜에 관한 언급은 workDate로, 시간대에 관한 언급은 workTime으로 묶어서 넣으세요. 프로필, 이전 검색 초안, 직전 질문에 있던 값을 다시 적는 경우에는 updatedFields에 넣지 마세요.
unrestrictedFields에도 이번 메시지에서 새로 무관으로 지정한 필드만 넣고, 이전 검색 초안의 값을 그대로 복사하지 마세요.
반드시 아래 JSON 객체만 반환하세요.
{
  "acknowledgement": "사용자 답변을 짧게 확인하는 문장",
  "updatedFields": ["district, jobKeywords, workDate, workTime, workConditions, certifications 중 이번 메시지에서 변경한 것만"],
  "searchDraft": {
    "districtName": "지역 이름 또는 null",
    "sigunguCode": "제공된 시군구 코드 또는 null",
    "jobKeywords": ["업무 키워드"],
    "workTime": "가능 시간 설명 또는 null",
    "workStartFrom": "YYYY-MM-DDTHH:MM:SS 또는 null",
    "workStartTo": "YYYY-MM-DDTHH:MM:SS 또는 null",
    "workStartTimeFrom": "HH:MM:SS 또는 null",
    "workStartTimeTo": "HH:MM:SS 또는 null",
    "preferredConditions": ["선호 조건"],
    "workConditionIds": [1],
    "certificationIds": [1],
    "unrestrictedFields": ["조건 없이 검색할 필드명"]
  }
}"""

QUESTION_BY_FIELD = {
    "district": "어느 지역에서 일하고 싶으세요?",
    "jobKeywords": "어떤 일을 찾고 계세요?",
    "workDate": "어떤 날에 근무하고 싶으신지 알려주세요.",
    "workTime": "어떤 시간대에 근무하고 싶으신지 알려주세요.",
}

EXAMPLE_ANSWERS_BY_FIELD = {
    "jobKeywords": ["카페 서빙", "주방 보조", "매장 정리"],
    "workDate": ["이번 주말", "3일 이내", "3일 뒤부터 5일 뒤까지"],
    "workTime": ["오전", "오후", "저녁"],
}


def start_agent(context: AgentContext) -> MessageResponse:
    """에이전트 진입 시 프로필 컨텍스트를 반영한 첫 질문을 반환한다."""
    selected_district = context.interest_districts[0] if len(context.interest_districts) == 1 else None
    draft = SearchDraft(
        district_name=selected_district.district_name if selected_district else None,
        sigungu_code=selected_district.sigungu_code if selected_district else None,
        work_condition_ids=context.preferred_work_condition_ids,
        certification_ids=context.verified_certification_ids,
    )
    missing_fields = _missing_fields(draft)
    next_question = _next_question(missing_fields, context)
    example_answers = _example_answers(missing_fields, context)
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
        example_answers=example_answers,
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
        f"보유 자격증 ID: {json.dumps(context.verified_certification_ids, ensure_ascii=False)}\n"
        f"선호 근무 시간: {json.dumps(context.preferred_work_times, ensure_ascii=False)}\n"
        f"선호 근무 조건: {json.dumps(context.preferred_work_conditions, ensure_ascii=False)}\n"
        f"선호 근무 조건 ID: {json.dumps(context.preferred_work_condition_ids, ensure_ascii=False)}\n"
        f"이전 검색 초안: {draft.model_dump_json(by_alias=True)}"
    )

    extraction = _extract_search_draft(client, developer_message, message)
    extraction = _normalize_relative_work_date(extraction, message, get_current_kst())

    updated_draft = _merge_draft(draft, extraction.search_draft, extraction.updated_fields)
    _apply_known_district_code(updated_draft, context)
    missing_fields = _missing_fields(updated_draft)
    ready_to_search = not missing_fields
    next_question = None if ready_to_search else _next_question(missing_fields, context)
    example_answers = [] if ready_to_search else _example_answers(missing_fields, context)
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
        example_answers=example_answers,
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
                model="gpt-5.4-mini",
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
    if not (draft.work_start_from or draft.work_start_to) and "workDate" not in draft.unrestricted_fields:
        missing_fields.append("workDate")
    if not (draft.work_time or draft.work_start_time_from or draft.work_start_time_to) and "workTime" not in draft.unrestricted_fields:
        missing_fields.append("workTime")
    return missing_fields


def _normalize_relative_work_date(
    extraction: SearchDraftExtraction,
    message: str,
    current_time: datetime,
) -> SearchDraftExtraction:
    """N일 이내·안 표현을 오늘부터의 제외형 날짜 범위로 고정한다."""
    match = re.search(r"(?<!\d)([1-9]\d*)\s*일\s*(?:이내|안(?:에)?)", message)
    if not match:
        return extraction

    start_date = current_time.astimezone(KST).date()
    end_date = start_date + timedelta(days=int(match.group(1)))
    normalized_draft = extraction.search_draft.model_copy(update={
        "work_start_from": datetime.combine(start_date, time.min),
        "work_start_to": datetime.combine(end_date, time.min),
    })
    return extraction.model_copy(update={
        "search_draft": normalized_draft,
        "updated_fields": sorted(set(extraction.updated_fields) | {"workDate"}),
    })


def _merge_draft(
    previous: SearchDraft,
    extracted: SearchDraft,
    updated_fields: list[str] | None = None,
) -> SearchDraft:
    """새 답변에서 얻은 값만 이전 검색 초안에 반영한다."""
    unrestricted_fields = set(previous.unrestricted_fields) | set(extracted.unrestricted_fields)
    changed_fields = (
        set(updated_fields) | set(extracted.unrestricted_fields)
        if updated_fields is not None
        else {"district", "jobKeywords", "workDate", "workTime", "workConditions", "certifications"}
    )
    if "district" in changed_fields and (extracted.district_name or extracted.sigungu_code):
        unrestricted_fields.discard("district")
    if "jobKeywords" in changed_fields and extracted.job_keywords:
        unrestricted_fields.discard("jobKeywords")
    if "workTime" in changed_fields and extracted.work_time:
        unrestricted_fields.discard("workTime")
    if "workTime" in changed_fields and (extracted.work_start_time_from or extracted.work_start_time_to):
        unrestricted_fields.discard("workTime")
    if "workDate" in changed_fields and (extracted.work_start_from or extracted.work_start_to):
        unrestricted_fields.discard("workDate")
    if "workConditions" in changed_fields and "workConditions" not in extracted.unrestricted_fields:
        if extracted.work_condition_ids:
            unrestricted_fields.discard("workConditions")
    if "certifications" in changed_fields and "certifications" not in extracted.unrestricted_fields:
        if extracted.certification_ids:
            unrestricted_fields.discard("certifications")
    if "workConditions" in changed_fields and "workConditions" in extracted.unrestricted_fields:
        work_condition_ids = []
    else:
        work_condition_ids = [] if "workConditions" in unrestricted_fields else extracted.work_condition_ids or previous.work_condition_ids
    if "certifications" in changed_fields and "certifications" in extracted.unrestricted_fields:
        certification_ids = []
    else:
        certification_ids = [] if "certifications" in unrestricted_fields else extracted.certification_ids or previous.certification_ids
    return SearchDraft(
        district_name=None if "district" in unrestricted_fields else extracted.district_name or previous.district_name,
        sigungu_code=None if "district" in unrestricted_fields else extracted.sigungu_code or previous.sigungu_code,
        job_keywords=[] if "jobKeywords" in unrestricted_fields else extracted.job_keywords or previous.job_keywords,
        work_time=None if "workTime" in unrestricted_fields else extracted.work_time or previous.work_time,
        work_start_from=None if "workDate" in unrestricted_fields else extracted.work_start_from or previous.work_start_from,
        work_start_to=None if "workDate" in unrestricted_fields else extracted.work_start_to or previous.work_start_to,
        work_start_time_from=None if "workTime" in unrestricted_fields else extracted.work_start_time_from or previous.work_start_time_from,
        work_start_time_to=None if "workTime" in unrestricted_fields else extracted.work_start_time_to or previous.work_start_time_to,
        preferred_conditions=extracted.preferred_conditions or previous.preferred_conditions,
        work_condition_ids=work_condition_ids,
        certification_ids=certification_ids,
        unrestricted_fields=sorted(unrestricted_fields),
    )


def _next_question(missing_fields: list[str], context: AgentContext) -> str:
    """여러 관심 지역이 있으면 선택 가능한 지역명을 함께 안내한다."""
    if missing_fields[0] == "district" and len(context.interest_districts) > 1:
        names = ", ".join(district.district_name for district in context.interest_districts)
        return f"등록하신 관심 지역 중 어디에서 일하고 싶으세요? ({names})"
    return QUESTION_BY_FIELD[missing_fields[0]]


def _example_answers(missing_fields: list[str], context: AgentContext) -> list[str]:
    """다음 질문에 표시할 고정 예시 또는 관심 지역명을 반환한다."""
    field = missing_fields[0]
    if field == "district":
        return [district.district_name for district in context.interest_districts]
    return EXAMPLE_ANSWERS_BY_FIELD[field]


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
