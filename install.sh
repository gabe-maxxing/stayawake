#!/bin/bash
# Install stayawake for the current user. On Linux this also installs the
# stayawake systemd user unit that `stayawake on` enables.
#   ./install.sh               install to ~/.local/bin
#   PREFIX=/opt/x ./install.sh install to /opt/x/bin
#   ./install.sh --uninstall   run `stayawake off` and remove everything
set -euo pipefail
cd "$(dirname "$0")"

PREFIX=${PREFIX:-$HOME/.local}
BINDIR=${BINDIR:-$PREFIX/bin}
SOUND_DIR=$BINDIR/../share/stayawake
UNIT_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user
UNIT=$UNIT_DIR/stayawake.service
OS=${STAYAWAKE_OS:-$(uname -s)}

user_systemd() {
  command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1
}

case "${1-}" in
  --uninstall)
    if [[ -x $BINDIR/stayawake ]]; then
      STAYAWAKE_NO_UPDATE_CHECK=1 "$BINDIR/stayawake" off >/dev/null || true
    fi
    rm -f "$BINDIR/stayawake" "$SOUND_DIR/whitney.wav" "$UNIT"
    if [[ $OS == Linux ]] && user_systemd; then
      systemctl --user daemon-reload || true
    fi
    echo "stayawake removed. Whitney is off duty."
    exit 0
    ;;
  '') ;;
  *) echo "Usage: ./install.sh [--uninstall]" >&2; exit 2 ;;
esac

install -d "$BINDIR"
install -m 755 stayawake "$BINDIR/stayawake"
if [[ -f docs/sounds/whitney.wav ]]; then
  install -d "$SOUND_DIR"
  install -m 644 docs/sounds/whitney.wav "$SOUND_DIR/whitney.wav"
fi
echo "Installed $BINDIR/stayawake"

if [[ $OS == Linux ]]; then
  install -d "$UNIT_DIR"
  # systemd treats % as a specifier, so escape it in the path.
  escaped=${BINDIR//%/%%}/stayawake
  escaped=${escaped//\\/\\\\}
  escaped=${escaped//&/\\&}
  sed "s|@STAYAWAKE@|$escaped|" packaging/systemd/stayawake.service > "$UNIT.tmp"
  mv -f "$UNIT.tmp" "$UNIT"
  echo "Installed $UNIT"
  if user_systemd; then
    systemctl --user daemon-reload
  else
    echo "No systemd user session found; stayawake will hold its own systemd-inhibit lock instead."
  fi
  command -v systemd-inhibit >/dev/null 2>&1 ||
    echo "Note: systemd-inhibit not found; stayawake will use GNOME power settings (gsettings)."
fi

case ":$PATH:" in
  *":$BINDIR:"*) ;;
  *) echo "Add $BINDIR to your PATH to run stayawake from anywhere." ;;
esac
echo "Try: stayawake on"
