from pydantic import BaseModel


class MessageRequest(BaseModel):
    message: str


class MessageResponse(BaseModel):
    reply: str


class OCRText(BaseModel):
    page: int
    text: str
    confidence: float


class OCRResponse(BaseModel):
    filename: str
    texts: list[OCRText]
