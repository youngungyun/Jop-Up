from fastapi import FastAPI

from app.agent_api import router


app = FastAPI(
    title="JobUp AI Agent Service",
    description="Spring 백엔드 내부 호출 전용 대화형 일자리 검색 에이전트입니다.",
    version="1.0.0",
    openapi_tags=[
        {"name": "AI 에이전트", "description": "LLM 기반 일자리 검색 조건 수집"},
    ],
)
app.include_router(router, prefix="/api")


@app.get("/health", include_in_schema=False)
def health():
    return {"status": "ok"}
