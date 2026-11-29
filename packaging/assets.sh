#!/bin/bash
# Install the files used by both the distro and per-user builds.
set -euo pipefail
cd "$(dirname "$0")/.."
source ./stayawake
destination=${2:?expected an asset directory}
poses=(asleep awake walk1 walk2 walk3 walk4)
case "$1" in
  install)
    install -d "$destination/sprites" "$destination/sounds"
    install -m 644 docs/sounds/bark.wav "$destination/sounds/bark.wav"
    for pose in "${poses[@]}"; do
      embedded_sprite "$pose" > "$destination/sprites/$pose.sprite"
      chmod 644 "$destination/sprites/$pose.sprite"
    done
    ;;
  uninstall)
    for pose in "${poses[@]}"; do rm -f "$destination/sprites/$pose.sprite"; done
    rm -f "$destination/sounds/bark.wav"
    rmdir "$destination/sounds" "$destination/sprites" "$destination" 2>/dev/null || true
    ;;
  *) exit 2 ;;
esac
