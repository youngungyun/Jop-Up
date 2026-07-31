import httpx

from app.config import SPRING_API_URL
from app.schemas import AgentContext


class SpringProfileError(RuntimeError):
    """Spring 프로필 조회 실패를 나타낸다."""


class SpringAuthenticationError(SpringProfileError):
    """Spring 액세스 토큰 검증 실패를 나타낸다."""


async def fetch_agent_context(authorization: str) -> AgentContext:
    """Spring의 내 모듈형 프로필을 에이전트 컨텍스트로 변환한다."""
    try:
        async with httpx.AsyncClient(base_url=SPRING_API_URL, timeout=10.0) as client:
            response = await client.get("/api/profile/me", headers={"Authorization": authorization})
    except httpx.HTTPError as error:
        raise SpringProfileError("Spring 프로필 API에 연결하지 못했습니다.") from error

    if response.status_code in {401, 403}:
        raise SpringAuthenticationError("유효하지 않은 액세스 토큰입니다.")
    if response.is_error:
        raise SpringProfileError("Spring 프로필 API가 조회에 실패했습니다.")

    profile = response.json()
    return AgentContext(
        experience_keywords=_details(profile.get("experienceList")),
        certification_names=_names(profile.get("certificationList")),
        preferred_work_times=_details(profile.get("preferWorkTimeList")),
        preferred_work_conditions=_details(profile.get("preferWorkConditionList")),
    )


def _details(items: object) -> list[str]:
    """응답 목록의 details 값만 추출한다."""
    if not isinstance(items, list):
        return []
    return [item["details"] for item in items if isinstance(item, dict) and isinstance(item.get("details"), str)]


def _names(items: object) -> list[str]:
    """자격증 응답 목록의 name 값만 추출한다."""
    if not isinstance(items, list):
        return []
    return [item["name"] for item in items if isinstance(item, dict) and isinstance(item.get("name"), str)]
