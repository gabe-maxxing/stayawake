#!/bin/bash
# Build from committed source, leaving the release changelog untouched.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:?expected ppa or ppa-sources}
case "$mode" in
  ppa) : "${DEBEMAIL:?set to the email registered with Launchpad}" ;;
  ppa-sources) ;;
  *) exit 2 ;;
esac
revision=${PPA_REVISION:-1}
[[ $revision =~ ^[1-9][0-9]*$ ]] || { echo 'PPA_REVISION must be a positive integer.' >&2; exit 2; }
series_list=${PPA_SERIES:-jammy noble}
read -r -a series_names <<< "$series_list"
work=$(mktemp -d)
printf 'Source packages will be written to %s\n' "$work"
for series in "${series_names[@]}"; do
  case "$series" in
    jammy) number=22.04 ;;
    noble) number=24.04 ;;
    *) echo "Unsupported Ubuntu series: $series" >&2; exit 2 ;;
  esac
  dest=$work/$series/stayawake
  mkdir -p "$dest"
  git archive HEAD | tar -x -C "$dest"
  (
    cd "$dest"
    version="$(dpkg-parsechangelog -S Version)+ppa${revision}~ubuntu$number"
    export DEBEMAIL=${DEBEMAIL:-91496499+gabe-maxxing@users.noreply.github.com}
    export DEBFULLNAME=${DEBFULLNAME:-Gabe Maxxing}
    dch --newversion "$version" --distribution "$series" --force-distribution \
      "Build the stayawake package for Ubuntu $number ($series)."
    if [[ $mode == ppa-sources ]]; then
      debuild -S -us -uc
    else
      args=(-S)
      if [[ -n ${DEBSIGN_KEYID:-} ]]; then args+=("-k$DEBSIGN_KEYID"); fi
      debuild "${args[@]}"
      dput ppa:gabe-maxxing/stayawake "../stayawake_${version}_source.changes"
    fi
  )
done
