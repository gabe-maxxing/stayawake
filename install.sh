#!/bin/bash
# Install stayawake for the current user. On Linux this also installs the
# stayawake systemd user unit that `stayawake on` enables.
#   ./install.sh               install to ~/.local/bin
#   PREFIX=/opt/x ./install.sh install to /opt/x/bin
#   ./install.sh --uninstall   run `stayawake off` and remove everything
set -euo pipefail
release_install() (
  local base=https://github.com/gabe-maxxing/stayawake/releases
  local url tag deb scratch
  local -a apt=(apt-get) fetch=(curl -qfsSL --proto '=https' --proto-redir '=https' --retry 2)
  if [[ $(uname -s) != Linux ]] || ! command -v apt-get >/dev/null; then
    echo 'The standalone installer requires Linux with apt. On macOS use Homebrew or a checkout.' >&2
    exit 1
  fi
  if (( EUID != 0 )); then apt=(sudo apt-get); fi
  case "${1:-}" in
    --uninstall) "${apt[@]}" remove -y stayawake; exit ;;
    '') ;;
    *) echo 'Usage: install.sh [--uninstall]' >&2; exit 2 ;;
  esac
  url=$("${fetch[@]}" --head -o /dev/null -w '%{url_effective}' "$base/latest")
  tag=${url##*/}
  if [[ $url != "$base/tag/$tag" || ! $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo 'Could not resolve a stable stayawake release.' >&2
    exit 1
  fi
  deb=stayawake_${tag#v}_all.deb
  scratch=$(mktemp -d)
  trap 'rm -rf "$scratch"' EXIT
  cd "$scratch"
  "${fetch[@]}" -o "$deb" "$base/download/$tag/$deb"
  "${fetch[@]}" -o SHA256SUMS "$base/download/$tag/SHA256SUMS"
  awk -v file="$deb" '$2 == file { print; n++ } END { exit n != 1 }' SHA256SUMS > package.sha256
  sha256sum --check --strict package.sha256
  "${apt[@]}" install -y "./$deb"
)

# A piped script has no checkout. Never use the caller's current directory
# as an implicit source of executable files.
installer=${BASH_SOURCE[0]:-}
if [[ -n $installer ]]; then
  cd "$(dirname "$installer")"
fi
if [[ -z $installer || ! -f packaging/assets.sh || ! -f stayawake ]]; then
  release_install "$@"
  exit
fi

PREFIX=${PREFIX:-$HOME/.local}
BINDIR=${BINDIR:-$PREFIX/bin}
ASSET_DIR=$BINDIR/../share/stayawake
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
    ./packaging/assets.sh uninstall "$ASSET_DIR"
    rm -f "$BINDIR/stayawake" "$UNIT"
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
./packaging/assets.sh install "$ASSET_DIR"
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
