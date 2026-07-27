from app import STT


class FakeSegment:
    def __init__(self, text):
        self.text = text


class FakeInfo:
    language = "ko"


class FakeModel:
    def transcribe(self, *_args, **_kwargs):
        return iter([FakeSegment("안녕"), FakeSegment("하세요")]), FakeInfo()


def test_transcribe_returns_joined_text(tmp_path, monkeypatch):
    audio_path = tmp_path / "voice.wav"
    audio_path.write_bytes(b"audio")
    monkeypatch.setattr(STT, "model", FakeModel())

    assert STT.transcribe(audio_path) == {"language": "ko", "text": "안녕하세요"}
