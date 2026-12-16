from __future__ import annotations

import json
import sys
from pathlib import Path

import pytest

# Allow `from start_team_call import …` when running `pytest functions/tests`.
_FUNCTIONS_ROOT = Path(__file__).resolve().parents[1]
if str(_FUNCTIONS_ROOT) not in sys.path:
    sys.path.insert(0, str(_FUNCTIONS_ROOT))


FIXTURES = Path(__file__).parent / "fixtures"


@pytest.fixture
def fixtures_dir() -> Path:
    return FIXTURES


def load_fixture(name: str) -> dict:
    return json.loads((FIXTURES / name).read_text(encoding="utf-8"))