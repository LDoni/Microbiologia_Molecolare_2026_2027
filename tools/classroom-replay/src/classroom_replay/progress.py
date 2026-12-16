from __future__ import annotations
import time
import math
import re

def capped_duration(seconds):
    if not math.isfinite(seconds) or seconds < 0:
        raise ValueError("Durata non valida")
    return min(seconds, 115.0)


def show_snakemake(jobs: list[str | tuple[str, str]], duration: float,
                   workflow: str = "analysis") -> None:
    if not math.isfinite(duration) or not 0 <= duration <= 240:
        raise ValueError("CLASSROOM_REPLAY_DURATION deve essere tra 0 e 240 secondi.")
    if not jobs:
        return

    parsed = [job if isinstance(job, tuple) else (job, "") for job in jobs]
    counts: dict[str, int] = {}
    for rule, _sample in parsed:
        counts[rule] = counts.get(rule, 0) + 1

    print("Building DAG of jobs...", flush=True)
    print("Using 1 core.", flush=True)
    print("Job stats:", flush=True)
    print("rule\t\tjobs", flush=True)
    for rule, count in counts.items():
        print(f"{rule}\t\t{count}", flush=True)
    print(f"total\t\t{len(parsed)}", flush=True)

    delay = capped_duration(duration) / len(parsed)
    for index, (rule, sample) in enumerate(parsed, 1):
        suffix = f" sample={sample}" if sample else ""
        print(f"\nrule {rule}:{suffix}\n    jobid: {index}", flush=True)
        if delay:
            time.sleep(delay)
        print(f"{index} of {len(parsed)} steps ({100 * index // len(parsed)}%) done", flush=True)
    print(f"Finished workflow: {workflow}", flush=True)


def show(stages: list[str], duration: float) -> None:
    jobs = [(re.sub(r"[^a-zA-Z0-9]+", "_", stage).strip("_").lower(), stage)
            for stage in stages]
    show_snakemake(jobs, duration)
