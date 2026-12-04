from __future__ import annotations
import time
import math

def show(stages: list[str], duration: float) -> None:
    if not math.isfinite(duration) or not 0 <= duration <= 60:
        raise ValueError("CLASSROOM_REPLAY_DURATION deve essere tra 0 e 60 secondi.")
    delay = max(duration, 0) / max(len(stages), 1)
    for stage in stages:
        print(f"{stage}…", flush=True)
        if delay:
            time.sleep(delay)
