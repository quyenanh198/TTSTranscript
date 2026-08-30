"""Unit tests for MPS device support in clone.resolve_device."""

from unittest.mock import patch
from app.services import clone


def _ti(cuda=False, mps=False):
    return {"installed": True, "cuda": cuda, "mps": mps, "version": "x"}


def test_auto_prefers_cuda_then_mps_then_cpu():
    with patch.object(clone, "torch_info", return_value=_ti(cuda=True, mps=True)):
        assert clone.resolve_device("auto") == "cuda"
    with patch.object(clone, "torch_info", return_value=_ti(mps=True)):
        assert clone.resolve_device("auto") == "mps"
    with patch.object(clone, "torch_info", return_value=_ti()):
        assert clone.resolve_device("auto") == "cpu"


def test_cpu_pref_wins_even_with_mps():
    with patch.object(clone, "torch_info", return_value=_ti(mps=True)):
        assert clone.resolve_device("cpu") == "cpu"
