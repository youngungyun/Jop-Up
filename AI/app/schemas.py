from pydantic import BaseModel, Field


class MessageRequest(BaseModel):
    message: str = Field(min_length=1, max_length=4000)


class MessageResponse(BaseModel):
    reply: str


class OCRResponse(BaseModel):
    certificate_names: list[str]


class STTResponse(BaseModel):
    language: str
    text: str
