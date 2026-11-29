#!/bin/bash
# Rebuild docs/whitney-walks.gif with asciinema 3 and agg.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ${1:-} == --session ]]; then
  export PATH="$PWD:$PATH"
  printf '$ stayawake walk\n'
  stayawake walk
  sleep 0.8
  printf '\033[2J\033[H$ stayawake bark\n'
  stayawake bark
  exit
fi

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
unset NO_COLOR
# A GIF has no audio track. Use the bell in the headless recording.
export TERM=xterm-256color STAYAWAKE_BARK="$scratch/absent.wav"
asciinema rec --headless --return --window-size 60x18 --output-format asciicast-v2 \
  --command './docs/record-whitney.sh --session' "$scratch/whitney.cast"
agg --theme github-dark --font-size 16 --line-height 1.15 --fps-cap 16 \
  --last-frame-duration 1.4 "$scratch/whitney.cast" docs/whitney-walks.gif
