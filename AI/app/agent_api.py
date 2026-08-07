import asyncio
import secrets

from fastapi import APIRouter, Header, HTTPException

from app.agent import run_agent, start_agent
from app.config import AI_INTERNAL_API_KEY
from app.schemas import AgentStartRequest, InternalMessageRequest, MessageResponse


router = APIRouter()


@router.post(
    "/internal/agent/start",
    response_model=MessageResponse,
    tags=["AI 에이전트"],
    summary="내부 AI 에이전트 시작",
    description="""
Spring 전용 내부 API입니다. 프론트는 이 API를 직접 호출하지 말고 Spring의 `POST /api/ai/agent/start`를 호출하세요.

Spring은 `X-AI-Service-Key` 헤더에 `AI_INTERNAL_API_KEY`를 넣고, 인증된 회원의 프로필 정보를 요청 본문으로 전달합니다.
응답의 `searchDraft`, `nextQuestion`은 Spring을 거쳐 프론트에 전달되며 다음 대화 요청의 상태로 사용됩니다.
""",
    responses={401: {"description": "서비스 키가 없거나 유효하지 않음"}, 503: {"description": "서비스 키 설정 누락"}},
)
async def start_agent_session(
    request: AgentStartRequest,
    service_key: str | None = Header(
        default=None,
        alias="X-AI-Service-Key",
        description="Spring과 FastAPI에 동일하게 설정한 AI_INTERNAL_API_KEY 값",
    ),
):
    """에이전트 진입 시 첫 질문을 반환한다."""
    _verify_service_key(service_key)
    return start_agent(request)


@router.post(
    "/internal/agent/messages",
    response_model=MessageResponse,
    tags=["AI 에이전트"],
    summary="내부 AI 에이전트 대화",
    description="""
Spring 전용 내부 API입니다. 프론트는 Spring의 `POST /api/ai/agent/messages`를 호출하세요.

`context`는 Spring이 매 요청마다 인증된 회원의 최신 프로필로 조립합니다.
`searchDraft`, `lastQuestion`은 직전 에이전트 응답 값을 그대로 전달해야 대화 조건이 누적됩니다.
`nextAction`이 `SHOW_JOB_RESULTS`이면 프론트는 Spring 응답의 검색 조건으로 공고 목록 화면으로 이동합니다.
""",
    responses={401: {"description": "서비스 키가 없거나 유효하지 않음"}, 503: {"description": "서비스 키 설정 누락, LLM API 키 미설정 또는 외부 LLM 호출 실패"}},
)
async def create_message(
    request: InternalMessageRequest,
    service_key: str | None = Header(
        default=None,
        alias="X-AI-Service-Key",
        description="Spring과 FastAPI에 동일하게 설정한 AI_INTERNAL_API_KEY 값",
    ),
):
    """사용자 메시지에 대한 LLM 답변을 반환한다."""
    _verify_service_key(service_key)
    try:
        return await asyncio.to_thread(
            run_agent,
            request.message,
            request.search_draft,
            request.context,
            request.last_question,
        )
    except RuntimeError as error:
        raise HTTPException(status_code=503, detail="AI 응답을 준비하지 못했습니다.") from error


def _verify_service_key(service_key: str | None) -> None:
    """Spring 외 호출을 막기 위해 서버 간 공유 키를 검증한다."""
    if not AI_INTERNAL_API_KEY:
        raise HTTPException(status_code=503, detail="AI 내부 서비스 키가 설정되지 않았습니다.")
    if service_key is None or not secrets.compare_digest(service_key, AI_INTERNAL_API_KEY):
        raise HTTPException(status_code=401, detail="유효하지 않은 AI 내부 서비스 키입니다.")
