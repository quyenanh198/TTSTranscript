"""Unit tests for F5-TTS device dtype resolution (no model/torch needed)."""

from app.services import f5


def test_mps_pins_float32(monkeypatch):
    calls = {}

    class FakeTorch:
        class cuda:  # noqa: N801
            @staticmethod
            def get_device_properties(_d):
                raise AssertionError("must not query cuda props on mps")
        float16 = "fp16"
        float32 = "fp32"

    assert f5._resolve_dtype(FakeTorch, "mps") == "fp32"
    assert f5._resolve_dtype(FakeTorch, "cpu") == "fp32"
