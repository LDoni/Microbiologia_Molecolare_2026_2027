from __future__ import annotations
import time

def show(stages: list[str], duration: float) -> None:
    delay = max(duration, 0) / max(len(stages), 1)
    for stage in stages:
        print(f"[replay] {stage}")
        if delay:
            time.sleep(delay)
