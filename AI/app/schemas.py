from datetime import datetime, time
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class AgentDistrict(BaseModel):
    """관심 지역명과 공고 조회에 사용할 시군구 코드를 함께 보관한다."""

    model_config = ConfigDict(populate_by_name=True)

    district_name: str = Field(alias="districtName", min_length=1, max_length=100)
    sigungu_code: str = Field(alias="sigunguCode", pattern=r"^\d{5}$")


class AgentContext(BaseModel):
    """Spring이 인증된 사용자 프로필에서 조립해 전달하는 최소 컨텍스트다."""

    model_config = ConfigDict(populate_by_name=True)

    interest_districts: list[AgentDistrict] = Field(
        default_factory=list, alias="interestDistricts", max_length=10,
        description="Spring이 사용자 프로필에서 조회한 관심 지역 목록",
    )
    experience_keywords: list[str] = Field(
        default_factory=list, alias="experienceKeywords", max_length=20,
        description="Spring이 사용자 프로필에서 조회한 경력 키워드",
    )
    certification_names: list[str] = Field(
        default_factory=list, alias="certificationNames", max_length=30,
        description="검증 완료된 보유 자격증명",
    )
    verified_certification_ids: list[int] = Field(
        default_factory=list,
        alias="verifiedCertificationIds",
        max_length=30,
        description="검증 완료된 보유 자격증 ID",
    )
    preferred_work_times: list[str] = Field(
        default_factory=list, alias="preferredWorkTimes", max_length=20,
        description="사용자가 프로필에서 설정한 선호 근무 시간",
    )
    preferred_work_conditions: list[str] = Field(
        default_factory=list, alias="preferredWorkConditions", max_length=20,
        description="사용자가 프로필에서 설정한 선호 근무 조건",
    )
    preferred_work_condition_ids: list[int] = Field(
        default_factory=list,
        alias="preferredWorkConditionIds",
        max_length=20,
        description="선호 근무 조건 ID",
    )


class SearchDraft(BaseModel):
    """대화 중 누적되는 공고 검색 조건 초안이다."""

    model_config = ConfigDict(populate_by_name=True)

    district_name: str | None = Field(default=None, alias="districtName", max_length=100, description="선택한 지역명")
    sigungu_code: str | None = Field(default=None, alias="sigunguCode", pattern=r"^\d{5}$", description="선택한 시군구 코드")
    job_keywords: list[str] = Field(default_factory=list, alias="jobKeywords", max_length=10, description="업무 검색 키워드")
    work_time: str | None = Field(default=None, alias="workTime", max_length=100, description="사용자가 말한 시간대 설명")
    work_start_from: datetime | None = Field(default=None, alias="workStartFrom", description="근무 가능 기간 시작")
    work_start_to: datetime | None = Field(default=None, alias="workStartTo", description="근무 가능 기간 종료 제외 시각")
    work_start_time_from: time | None = Field(default=None, alias="workStartTimeFrom", description="근무 가능 시간대 시작")
    work_start_time_to: time | None = Field(default=None, alias="workStartTimeTo", description="근무 가능 시간대 종료")
    preferred_conditions: list[str] = Field(default_factory=list, alias="preferredConditions", max_length=10, description="사용자가 말한 선호 근무 조건")
    work_condition_ids: list[int] = Field(default_factory=list, alias="workConditionIds", max_length=20, description="선택한 근무 조건 ID")
    certification_ids: list[int] = Field(default_factory=list, alias="certificationIds", max_length=30, description="선택한 자격증 ID")
    unrestricted_fields: list[Literal[
        "district", "jobKeywords", "workDate", "workTime", "workConditions", "certifications"
    ]] = Field(
        default_factory=list,
        alias="unrestrictedFields",
        description="무관으로 선택해 재질문하지 않을 조건 필드",
    )


class SearchDraftExtraction(BaseModel):
    """LLM이 사용자 답변에서 추출하는 조건 정리 결과다."""

    model_config = ConfigDict(populate_by_name=True)

    acknowledgement: str = Field(min_length=1, max_length=200)
    updated_fields: list[Literal[
        "district", "jobKeywords", "workDate", "workTime", "workConditions", "certifications"
    ]] = Field(default_factory=list, alias="updatedFields")
    search_draft: SearchDraft = Field(alias="searchDraft")


class MessageRequest(BaseModel):
    """사용자 답변과 직전 검색 초안을 담는 요청이다."""

    model_config = ConfigDict(populate_by_name=True)

    message: str = Field(
        min_length=1,
        max_length=4000,
        description="사용자가 현재 질문에 답한 내용입니다.",
        examples=["평일 오전에 식당에서 일하고 싶어요."],
    )


class AgentStartRequest(AgentContext):
    """Spring이 에이전트 시작 시 전달하는 사용자 컨텍스트다."""


class InternalMessageRequest(MessageRequest):
    """Spring이 FastAPI 내부 에이전트 API에 전달하는 대화 요청이다."""

    context: AgentContext = Field(description="Spring이 최신 프로필로 조립한 사용자 컨텍스트")
    search_draft: SearchDraft = Field(
        default_factory=SearchDraft,
        alias="searchDraft",
        description="직전 응답에서 받은 검색 조건 초안입니다.",
    )
    last_question: str | None = Field(
        default=None,
        alias="lastQuestion",
        max_length=200,
        description="직전 응답에서 사용자에게 보여준 질문입니다.",
    )


class MessageResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    reply: str = Field(description="사용자에게 보여줄 안내 문장입니다.")
    search_draft: SearchDraft = Field(alias="searchDraft", description="누적된 공고 검색 조건입니다.")
    missing_fields: list[str] = Field(alias="missingFields", description="아직 필요한 조건 목록입니다.")
    next_question: str | None = Field(alias="nextQuestion", description="다음에 물어볼 고정 질문입니다.")
    example_answers: list[str] = Field(
        default_factory=list,
        alias="exampleAnswers",
        description="다음 질문에 표시할 선택 예시입니다. 사용자는 직접 입력할 수도 있습니다.",
    )
    ready_to_search: bool = Field(alias="readyToSearch", description="공고 목록으로 이동 가능한지 여부입니다.")
    next_action: Literal["CONTINUE_CONVERSATION", "SHOW_JOB_RESULTS"] = Field(
        alias="nextAction",
        description="CONTINUE_CONVERSATION이면 대화 유지, SHOW_JOB_RESULTS이면 공고 목록 화면으로 이동",
    )


class OCRResponse(BaseModel):
    certificate_names: list[str] = Field(
        description="인식된 자격증명 목록입니다. 인식 결과가 없으면 빈 배열을 반환합니다.",
        examples=[["정보처리기사"]],
    )


class STTResponse(BaseModel):
    language: str = Field(description="감지된 음성 언어의 ISO 639-1 코드입니다.", examples=["ko"])
    text: str = Field(description="음성 인식 결과 텍스트입니다.", examples=["안녕하세요, JobUp입니다."])
