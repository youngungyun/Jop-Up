from openai import OpenAI, OpenAIError

from app.config import GMS_API_KEY, GMS_BASE_URL


def run_agent(message: str) -> str:
    """사용자 메시지를 GMS LLM에 전달하고 답변을 반환한다."""
    if not GMS_API_KEY:
        raise RuntimeError("GMS API 키가 설정되지 않았습니다.")

    client = OpenAI(api_key=GMS_API_KEY, base_url=GMS_BASE_URL)
    try:
        completion = client.chat.completions.create(
            model="gpt-4o-mini",
            messages=[
                {"role": "developer", "content": "당신은 시니어를 돕는 JobUp 일자리 비서입니다. 필요하다면 tool을 사용하고 항상 쉬운 한국어로 답하세요."},
                {"role": "user", "content": message},
            ],
        )
    except OpenAIError as error:
        raise RuntimeError("LLM 응답을 받지 못했습니다.") from error

    reply = completion.choices[0].message.content
    if not reply:
        raise RuntimeError("LLM이 빈 응답을 반환했습니다.")
    return reply
