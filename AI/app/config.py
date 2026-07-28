from pathlib import Path

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """환경 변수와 AI 폴더의 .env 설정을 읽는다."""

    model_config = SettingsConfigDict(
        env_file=Path(__file__).resolve().parent.parent / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    spring_api_url: str = "http://localhost:8080"
    gpu_concurrency: int = Field(default=2, ge=1)
    gms_api_key: str = ""
    gms_base_url: str = "https://gms.ssafy.io/gmsapi/api.openai.com/v1"


settings = Settings()
SPRING_API_URL = settings.spring_api_url
GPU_CONCURRENCY = settings.gpu_concurrency
GMS_API_KEY = settings.gms_api_key
GMS_BASE_URL = settings.gms_base_url
