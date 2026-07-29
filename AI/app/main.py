from fastapi import FastAPI

from app.api import router

app = FastAPI(
    title="JobUp AI Service",
    description="""
JobUp에서 사용하는 AI 처리 API입니다.

- **AI 에이전트**: 사용자 질문에 대한 LLM 답변을 반환합니다.
- **OCR**: 자격증 이미지 또는 PDF에서 자격증명을 추출합니다.
- **STT**: 음성 파일을 한국어 텍스트로 변환합니다.

OCR과 STT는 GPU를 공유하므로 요청이 동시에 들어오면 순차 처리될 수 있습니다.
""",
    version="1.0.0",
    openapi_tags=[
        {"name": "AI 에이전트", "description": "LLM 기반 사용자 질의 응답"},
        {"name": "OCR", "description": "자격증 이미지·PDF 텍스트 인식"},
        {"name": "STT", "description": "음성 파일 텍스트 변환"},
    ],
)
app.include_router(router, prefix="/api")

@app.get("/")
def read_root():
    return {"message": "Hello from FastAPI"}
