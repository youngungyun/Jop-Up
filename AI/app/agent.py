import json
from datetime import datetime
from typing import Any
from zoneinfo import ZoneInfo

from openai import OpenAI, OpenAIError

from app.config import GMS_API_KEY, GMS_BASE_URL
from app.spring import get_job_posts


JOB_SEARCH_TOOL = {
    "type": "function",
    "function": {
        "name": "search_job_posts",
        "description": "시군구 코드 기준으로 현재 모집 중인 공고를 조회한다.",
        "parameters": {
            "type": "object",
            "properties": {},
            "additionalProperties": False,
        },
    },
}

SYSTEM_PROMPT = """당신은 시니어를 돕는 JobUp 일자리 비서입니다.
항상 쉬운 한국어로 답하세요.
공고를 찾거나 추천해 달라는 질문에는 search_job_posts 도구를 호출하고, 조회 결과에 없는 공고를 만들지 마세요.
현재 공고 검색 도구는 사용자 지역 기준 조회만 지원합니다. 기간·급여·직종 조건은 공고 결과를 안내할 때 반영하되, DB 검색 조건으로 처리됐다고 말하지 마세요.
상대 날짜(예: 3일 이내)는 제공된 현재 시각을 기준으로 해석하세요.
지역 정보가 없으면 공고를 조회하지 말고 희망 지역을 먼저 질문하세요.
사용자가 명시적으로 저장을 요청하지 않은 대화 조건은 이번 대화의 임시 조건으로만 취급하세요.
공고 신청은 도구로 처리하지 말고, 공고 상세 화면에서 신청하도록 안내하세요."""


def _execute_tool(name: str, sigungu_code: str | None) -> dict[str, Any]:
    """LLM이 요청한 허용 도구를 실행하고, 실패도 모델이 안내할 수 있게 결과로 반환한다."""
    if name != "search_job_posts":
        return {"error": "지원하지 않는 도구입니다."}
    if not sigungu_code:
        return {"error": "사용자 지역 정보가 없어 공고를 조회할 수 없습니다."}

    try:
        return {"job_posts": get_job_posts(sigungu_code)}
    except ValueError:
        return {"error": "시군구 코드는 숫자 5자리여야 합니다."}
    except RuntimeError:
        return {"error": "지금은 공고 정보를 조회하지 못했습니다. 잠시 후 다시 시도해 주세요."}


def run_agent(
        message: str,
        sigungu_code: str | None = None,
        profile_summary: str | None = None,
        conversation_summary: str | None = None,
) -> str:
    """사용자 메시지를 GMS LLM에 전달하고 답변을 반환한다."""
    if not GMS_API_KEY:
        raise RuntimeError("GMS API 키가 설정되지 않았습니다.")

    client = OpenAI(api_key=GMS_API_KEY, base_url=GMS_BASE_URL)
    current_time = datetime.now(ZoneInfo("Asia/Seoul")).isoformat(timespec="minutes")
    location_context = sigungu_code or "제공되지 않음"
    messages: list[dict[str, Any]] = [
        {
            "role": "developer",
            "content": (
                f"{SYSTEM_PROMPT}\n\n"
                f"현재 한국 시각: {current_time}\n"
                f"사용자 시군구 코드: {location_context}\n"
                f"사용자 프로필 요약: {profile_summary or '제공되지 않음'}\n"
                f"최근 대화 요약: {conversation_summary or '제공되지 않음'}"
            ),
        },
        {"role": "user", "content": message},
    ]

    try:
        for _ in range(2):
            completion = client.chat.completions.create(
                model="gpt-4o-mini",
                messages=messages,
                tools=[JOB_SEARCH_TOOL],
            )
            assistant_message = completion.choices[0].message
            tool_calls = assistant_message.tool_calls or []
            if not tool_calls:
                if not assistant_message.content:
                    raise RuntimeError("LLM이 빈 응답을 반환했습니다.")
                return assistant_message.content

            messages.append({
                "role": "assistant",
                "content": assistant_message.content,
                "tool_calls": [
                    {
                        "id": tool_call.id,
                        "type": "function",
                        "function": {
                            "name": tool_call.function.name,
                            "arguments": tool_call.function.arguments,
                        },
                    }
                    for tool_call in tool_calls
                ],
            })
            for tool_call in tool_calls:
                result = _execute_tool(tool_call.function.name, sigungu_code)
                messages.append({
                    "role": "tool",
                    "tool_call_id": tool_call.id,
                    "content": json.dumps(result, ensure_ascii=False),
                })
    except OpenAIError as error:
        raise RuntimeError("LLM 응답을 받지 못했습니다.") from error

    raise RuntimeError("도구 호출 뒤 최종 답변을 받지 못했습니다.")
