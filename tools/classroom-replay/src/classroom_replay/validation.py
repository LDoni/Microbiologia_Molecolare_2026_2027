from __future__ import annotations
import hashlib
from pathlib import Path

class ValidationError(ValueError):
    pass

def digest(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()

def validate_file(path: Path, expected: str | None) -> None:
    if not path.is_file():
        raise ValidationError(f"required input does not exist or is not a file: {path}")
    if expected and digest(path) != expected:
        raise ValidationError(f"unsupported input dataset (SHA-256 mismatch): {path}")

def safe_output(path: Path) -> None:
    if path.exists():
        raise ValidationError(f"output path already exists; choose a new directory: {path}")
    if not path.parent.exists():
        raise ValidationError(f"parent directory does not exist: {path.parent}")
