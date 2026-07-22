from pydantic import BaseModel


class MessageRequest(BaseModel):
    message: str


class MessageResponse(BaseModel):
    reply: str


class OCRResponse(BaseModel):
    certificate_names: list[str]


class STTResponse(BaseModel):
    language: str
    text: str
