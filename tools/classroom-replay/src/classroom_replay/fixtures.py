from __future__ import annotations
import json
from pathlib import Path

def toolkit_root() -> Path:
    return Path(__file__).resolve().parents[2]

def load_manifest() -> dict:
    with (toolkit_root() / "fixtures" / "manifest.json").open() as handle:
        return json.load(handle)

def project_root() -> Path:
    return toolkit_root().parents[1]
