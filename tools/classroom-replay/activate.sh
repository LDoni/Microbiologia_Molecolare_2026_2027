#!/usr/bin/env bash
# Source this file after activating the classroom Conda environment.
_micromol_replay_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_micromol_project="$(cd "$_micromol_replay_dir/../.." && pwd)"
_micromol_path=":${PATH}:"
# Remove the legacy bin directory if this terminal previously used it.
_micromol_path="${_micromol_path//:$_micromol_replay_dir\/bin:/:}"
PATH="${_micromol_path#:}"
PATH="${PATH%:}"
case ":$PATH:" in
  *":$_micromol_replay_dir/student-bin:"*) ;;
  *) PATH="$_micromol_replay_dir/student-bin:$PATH" ;;
esac
export PATH
case ":${MANPATH:-}:" in
  *":$_micromol_replay_dir/man:"*) ;;
  *) export MANPATH="$_micromol_replay_dir/man:${MANPATH:-}" ;;
esac
MICROMOL_LAB01_READS="${MICROMOL_LAB01_READS:-$_micromol_project/raw_fastqc}"
case "$MICROMOL_LAB01_READS" in
  /*) ;;
  *) MICROMOL_LAB01_READS="$_micromol_project/$MICROMOL_LAB01_READS" ;;
esac
export MICROMOL_LAB01_READS
export CLASSROOM_REPLAY_DURATION="${CLASSROOM_REPLAY_DURATION:-210}"
hash -r
unset _micromol_replay_dir _micromol_project _micromol_path
