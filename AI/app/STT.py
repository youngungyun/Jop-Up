"""GPU 기반 faster-whisper 음성 인식 모듈."""

from __future__ import annotations

import argparse
import threading
from pathlib import Path

from faster_whisper import WhisperModel


model: WhisperModel | None = None
_model_lock = threading.Lock()


def _get_model() -> WhisperModel:
    """GPU에서 실행할 빠른 기본 STT 모델을 불러온다."""
    global model
    if model is None:
        with _model_lock:
            if model is None:
                model = WhisperModel("medium", device="cuda", compute_type="float16")
    return model


def transcribe(audio_path: str | Path, language: str = "ko") -> dict[str, str]:
    """오디오 파일을 한국어 텍스트로 변환한다."""
    path = Path(audio_path)
    if not path.is_file():
        raise FileNotFoundError(f"오디오 파일을 찾을 수 없습니다: {path}")

    segments, info = _get_model().transcribe(
        str(path), language=language, beam_size=1, vad_filter=True
    )
    return {"language": info.language, "text": "".join(segment.text for segment in segments).strip()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="오디오를 한국어 텍스트로 변환합니다.")
    parser.add_argument("audio_path")
    args = parser.parse_args()
    print(transcribe(args.audio_path))
