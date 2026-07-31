from pydantic import BaseModel, Field


class MessageRequest(BaseModel):
    message: str = Field(
        min_length=1,
        max_length=4000,
        description="AI 에이전트에게 전달할 사용자 질문입니다.",
        examples=["내일 점심 정도에 짧게 할 수 있는 식당일을 찾고 있어."],
    )
    sigungu_code: str | None = Field(
        default=None,
        alias="sigunguCode",
        pattern=r"^\d{5}$",
        description="사용자 기준 시군구 코드 5자리입니다. 공고 조회 도구에서 사용합니다.",
        examples=["29200"],
    )
    profile_summary: str | None = Field(
        default=None,
        alias="profileSummary",
        max_length=2000,
        description="Spring이 인증된 사용자 프로필에서 만든 최소 요약입니다.",
    )
    conversation_summary: str | None = Field(
        default=None,
        alias="conversationSummary",
        max_length=2000,
        description="Spring이 conversationId 기준으로 만든 최근 대화 요약입니다.",
    )

class MessageResponse(BaseModel):
    reply: str = Field(description="AI 에이전트가 생성한 한국어 답변입니다.")


class OCRResponse(BaseModel):
    certificate_names: list[str] = Field(
        description="인식된 자격증명 목록입니다. 인식 결과가 없으면 빈 배열을 반환합니다.",
        examples=[["정보처리기사"]],
    )


class STTResponse(BaseModel):
    language: str = Field(description="감지된 음성 언어의 ISO 639-1 코드입니다.", examples=["ko"])
    text: str = Field(description="음성 인식 결과 텍스트입니다.", examples=["안녕하세요, JobUp입니다."])
