#!/bin/bash
# Linux backend tests. Uses test doubles for systemd-inhibit, systemctl and
# gsettings so they run on any Linux box, including CI runners without a
# logind session.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$PWD

fail() { echo "FAIL: $*" >&2; exit 1; }
export STAYAWAKE_OS=Linux STAYAWAKE_NO_UPDATE_CHECK=1 NO_COLOR=1
export STUB_DIR STUB_LOG HOME XDG_STATE_HOME XDG_CONFIG_HOME
PATH="$repo/tests/stubs:$PATH"
scratch=$(mktemp -d)
trap 'pkill -f "$scratch" 2>/dev/null || true; rm -rf "$scratch"' EXIT

fresh() {
  unset STUB_INHIBIT_FAIL STUB_GNOME STUB_SYSTEMD
  local dir
  dir=$(mktemp -d "$scratch/case.XXXX")
  HOME=$dir/home STUB_DIR=$dir STUB_LOG=$dir/log
  XDG_STATE_HOME=$HOME/.local/state XDG_CONFIG_HOME=$HOME/.config
  mkdir -p "$HOME"; : > "$STUB_LOG"
  # Run from a copy inside the case dir, so pkill above can find holders.
  cp "$repo/stayawake" "$dir/stayawake"
  sa="$dir/stayawake"
}
holder() { cat "$XDG_STATE_HOME/stayawake/inhibit.pid"; }
# Live (non-zombie) members of a process group.
group_alive() { pgrep -g "$1" --runstates R,S,D,T,I >/dev/null; }

echo '1. systemd-inhibit lock, held and released'
fresh
"$sa" status | grep -qx 'OFF — this computer can sleep.' || fail 'initial status'
"$sa" on | grep '^ON .*(systemd-inhibit)' >/dev/null || fail 'on'
grep -q -- '--what=sleep:idle:handle-lid-switch --who=stayawake' "$STUB_LOG" || fail 'inhibit args'
pid=$(holder); kill -0 "$pid" || fail 'holder not running'
pgrep -g "$pid" -f 'sleep infinity' >/dev/null || fail 'no inhibited child'
"$sa" on | grep '^ON ' >/dev/null || fail 'second on'
[[ $(grep -c -- --what= "$STUB_LOG") == 1 ]] || fail 'second on took another lock'
"$sa" status | grep -q '^ON ' || fail 'status while on'
"$sa" off | grep -q '^OFF ' || fail 'off'
sleep 0.3
! group_alive "$pid" || fail 'process group survived off'
"$sa" buddy | grep -q 'Whitney · off duty' || fail 'buddy'

echo '2. lid-switch lock refused → sleep and idle only'
fresh; export STUB_INHIBIT_FAIL=lid
"$sa" on | grep '^ON ' >/dev/null || fail 'on without lid'
grep -q -- '--what=sleep:idle --who' "$STUB_LOG" || fail 'no sleep:idle retry'
"$sa" off >/dev/null

echo '3. watchdog notices a lost lock'
fresh
"$sa" on >/dev/null
kill -- "-$(holder)"; sleep 0.3
out=$("$sa" status 2>&1)
grep -q '^OFF ' <<< "$out" || fail 'status after kill'
grep -q 'sleep lock was lost' <<< "$out" || fail 'watchdog silent'
"$sa" buddy 2>/dev/null | grep -q 'Whitney · lock lost' || fail 'alert buddy'
"$sa" on | grep '^ON ' >/dev/null || fail 're-arm'
"$sa" off >/dev/null
"$sa" status 2>&1 | grep -q 'lock was lost' && fail 'watchdog after off'

echo '4. GNOME fallback when logind is missing'
fresh; export STUB_INHIBIT_FAIL=all STUB_GNOME=1
"$sa" on | grep '^ON .*(GNOME power settings)' >/dev/null || fail 'gnome on'
[[ $(cat "$STUB_DIR/gsettings/org.gnome.settings-daemon.plugins.power.sleep-inactive-ac-type") == "'nothing'" ]] || fail 'ac not set'
[[ $(cat "$STUB_DIR/gsettings/org.gnome.desktop.session.idle-delay") == 'uint32 0' ]] || fail 'idle not set'
"$sa" off | grep -q '^OFF ' || fail 'gnome off'
[[ $(cat "$STUB_DIR/gsettings/org.gnome.settings-daemon.plugins.power.sleep-inactive-ac-type") == "'suspend'" ]] || fail 'ac not restored'
[[ ! -e $XDG_STATE_HOME/stayawake/gnome-restore ]] || fail 'restore file left'

echo '5. nothing available → clear error'
fresh; export STUB_INHIBIT_FAIL=all
if "$sa" on 2> "$STUB_DIR/err"; then fail 'on succeeded without a backend'; fi
grep -q 'couldn’t take a sleep lock' "$STUB_DIR/err" || fail 'error text'

echo '6. install.sh + systemd user unit'
fresh; export STUB_SYSTEMD=1
prefix="$STUB_DIR/my prefix"
PREFIX="$prefix" ./install.sh > "$STUB_DIR/install.out"
unit=$XDG_CONFIG_HOME/systemd/user/stayawake.service
grep -qxF "ExecStart=\"$prefix/bin/stayawake\" _hold" "$unit" || fail 'unit ExecStart'
grep -qx 'Restart=on-failure' "$unit" || fail 'unit restart'
grep -q 'systemctl daemon-reload' "$STUB_LOG" || fail 'daemon-reload'
"$prefix/bin/stayawake" on | grep "^ON .*via stayawake.service" >/dev/null || fail 'unit on'
grep -q 'systemctl enable --now stayawake.service' "$STUB_LOG" || fail 'enable --now'
"$prefix/bin/stayawake" off | grep -q '^OFF ' || fail 'unit off'
grep -q 'systemctl disable --now stayawake.service' "$STUB_LOG" || fail 'disable --now'
PREFIX="$prefix" ./install.sh --uninstall >/dev/null
[[ ! -e $prefix/bin/stayawake && ! -e $unit ]] || fail 'uninstall'

echo '7. macOS path untouched'
STAYAWAKE_OS=Darwin ./stayawake --help | grep -q 'Keep your Mac awake' || fail 'darwin help'
STAYAWAKE_OS=Darwin ./stayawake --help | grep -q 'administrator password' || fail 'darwin sudo note'
./stayawake --help | grep -q 'systemd-inhibit' || fail 'linux help'

echo 'Linux tests passed.'
