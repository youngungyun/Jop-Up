from typing import Any

import httpx

from app.config import SPRING_API_URL


def get_job_posts(sigungu_code: str) -> list[dict[str, Any]]:
    """시군구 코드에 해당하는 모집 공고를 Spring에서 조회한다."""
    if len(sigungu_code) != 5 or not sigungu_code.isdigit():
        raise ValueError("시군구 코드는 숫자 5자리여야 합니다.")

    try:
        response = httpx.get(
            f"{SPRING_API_URL.rstrip('/')}/api/job-posts",
            params={"sigunguCode": sigungu_code},
            timeout=10.0,
        )
        response.raise_for_status()
        job_posts = response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise RuntimeError("공고 정보를 조회하지 못했습니다.") from error

    if not isinstance(job_posts, list):
        raise RuntimeError("공고 조회 응답 형식이 올바르지 않습니다.")

    # LLM에는 답변에 필요한 필드만 전달해 불필요한 토큰 사용을 줄인다.
    return [
        {
            "id": job_post.get("id"),
            "title": job_post.get("title"),
            "workStartAt": job_post.get("workStartAt"),
            "workEndAt": job_post.get("workEndAt"),
            "pay": job_post.get("pay"),
            "addressBase": job_post.get("addressBase"),
            "sigungu": job_post.get("sigungu"),
            "remainingCount": job_post.get("remainingCount"),
            "applicationDeadline": job_post.get("applicationDeadline"),
        }
        for job_post in job_posts
        if isinstance(job_post, dict)
    ]
