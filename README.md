<p align="center">
  <img src="docs/whitney-logo.png" width="112" alt="Whitney, the stayawake logo">
</p>

<h1 align="center">stayawake</h1>

<p align="center">
  <a href="#install-with-homebrew">Install</a> ·
  <a href="#ubuntu-and-other-linux">Ubuntu</a> ·
  <a href="#whitney-your-terminal-watchdog">Meet Whitney</a> ·
  <a href="#whitneys-bed">Wake Whitney</a>
</p>

**Keep your Mac awake while your agents work.**

Install stayawake when a long-running agent, build, or script needs your Mac
to stay awake. Use `stayawake on` before starting, then `stayawake off` to
restore normal sleep. `stayawake status` tells you which mode you’re in.

**Meet Whitney, the real-life Dogo Argentino behind stayawake.** Her head is the logo and her full-body sprite is your terminal watchdog.

![Animated terminal preview of Whitney on watch, asleep, and showing an example release alert.](docs/whitney-terminal.gif)

[![CI](https://github.com/Gabriellvl/stayawake/actions/workflows/ci.yml/badge.svg)](https://github.com/Gabriellvl/stayawake/actions/workflows/ci.yml)

| Command | What it does |
| --- | --- |
| `stayawake on` | Keeps your Mac awake |
| `stayawake off` | Allows normal sleep |
| `stayawake` or `stayawake status` | Shows the current setting |
| `stayawake buddy` | Shows Whitney the Dogo Argentino, on watch or asleep |
| `stayawake walk` | Takes Whitney for a short walk |
| `stayawake bark` | Shows her alert pose and plays her bark |
| `stayawake updates` | Checks GitHub for a newer release |
| `stayawake updates --open` | Opens the release page |

## Install with Homebrew

```bash
brew install Gabriellvl/tap/stayawake
stayawake status
```

Use `brew upgrade Gabriellvl/tap/stayawake` to update. Use
`brew uninstall Gabriellvl/tap/stayawake` to remove the command. Run
`stayawake off` before uninstalling if you want to restore normal sleep.

`stayawake --help` lists all commands and `stayawake --version` shows
the installed version. If your installed release predates the terminal buddy,
use [the Git checkout](#run-from-the-repo) to try the latest code.

## Ubuntu and other Linux

stayawake runs on Ubuntu 24.04 and other systemd-based distributions with
the same commands: `stayawake on`, `stayawake off` and `stayawake status`.
No `sudo` is needed.

```bash
git clone https://github.com/Gabriellvl/stayawake.git
cd stayawake
./install.sh          # installs ~/.local/bin/stayawake and the user unit
stayawake on
```

- **systemd-inhibit first.** `stayawake on` takes a `systemd-inhibit` block
  lock on sleep, idle and the lid switch. If polkit refuses the lid-switch
  lock (some setups do outside a login session), Whitney keeps sleep and idle.
- **User unit.** `install.sh` adds `~/.config/systemd/user/stayawake.service`.
  `stayawake on` runs `systemctl --user enable --now stayawake.service`, so the
  lock comes back after you log in again, just as the macOS setting persists.
  `stayawake off` disables it. Without a systemd user session, stayawake holds
  the lock in a detached background process instead.
- **GNOME fallback.** Without logind, stayawake sets the GNOME power settings
  (`sleep-inactive-ac-type`, `sleep-inactive-battery-type`, `idle-delay`) with
  `gsettings` and restores your previous values on `stayawake off`.
- **Whitney's watchdog.** The unit restarts the lock if it ever drops. If the
  lock is lost anyway, `stayawake status` says so and Whitney shows up alert.
  Run `stayawake on` to re-arm.

Check the lock with `systemd-inhibit --list`. Remove everything with
`./install.sh --uninstall`, which runs `stayawake off` first. State lives in
`~/.local/state/stayawake` and the release check cache in `~/.cache/stayawake`.

## Whitney, your terminal watchdog

<img src="docs/whitney-logo.png" width="52" align="right" alt="">

The white Dogo Argentino who inspired stayawake now has three terminal poses.
She stands watch when your Mac is set to stay awake, curls up when it can
sleep, and perks up when there is a new release. Run `stayawake buddy` to see
her and check your Mac's sleep setting.

During normal interactive use, stayawake checks the public GitHub release
page at most once a day after a successful check. A network failure is
retried after 15 minutes. Whitney alerts you once per new version. The check
times out after two seconds. Set `STAYAWAKE_NO_UPDATE_CHECK=1` to disable
automatic checks, or run `stayawake updates` to check on demand. Set
`NO_COLOR=1` for plain text art.

For email, use **Watch → Custom → Releases** on
[GitHub](https://github.com/Gabriellvl/stayawake) and enable email for
watched repositories in your
[notification settings](https://github.com/settings/notifications).

## Whitney walks and barks

![Whitney walks across the terminal, stands watch, then raises a WOOF speech bubble.](docs/whitney-walks.gif)

Run `stayawake walk` to see Whitney stretch her legs, or `stayawake bark` to see her perk up and hear her bark. Both commands leave the computer's sleep setting alone. After a successful `stayawake on`, Whitney walks in and stands watch. Piped output, `TERM=dumb`, and `NO_COLOR` get one static sprite. Small terminals also get a still pose.

`on` and `off` are silent by default. To hear one shift change, run `STAYAWAKE_SOUND=1 stayawake on`. To hear both, export `STAYAWAKE_SOUND=1` in your shell. An explicit `stayawake bark` always requests playback.

To use a WAV you have the rights to, choose one file or start a collection. These paths work on both macOS and Linux.

```bash
STAYAWAKE_BARK="$HOME/Music/whitney.wav" stayawake bark

mkdir -p "$HOME/.config/stayawake/barks"
cp "$HOME/Music/whitney.wav" "$HOME/.config/stayawake/barks/"
stayawake bark
```

An explicit file takes priority. With no override, Whitney picks a random readable `*.wav` from the collection. macOS uses `afplay`. Linux tries `pw-play`, `paplay`, then `aplay`. If there is no usable recording or player, Whitney rings the terminal bell. Whether you hear the bell depends on your terminal settings.

Gabe's recording of Whitney is pending, so the bell is the default sound for now. [Recording credits](docs/sounds/CREDITS.md)

To rebuild the GIF from the real CLI, install asciinema 3 and agg, then run [the recording script](docs/record-whitney.sh) with `./docs/record-whitney.sh`.

## Demo video

<img src="docs/whitney-logo.png" width="42" align="right" alt="">

*Video coming soon. The terminal GIF above previews the sleep switch and release alerts.*

## Download from GitHub

The [latest release](https://github.com/Gabriellvl/stayawake/releases/latest)
offers the standalone script and a macOS archive with the script, README,
and license. Verify your download with the matching entry in `SHA256SUMS`
(`shasum -a 256 <filename>`).


From the folder containing the downloaded or extracted script:

```bash
mkdir -p "$HOME/.local/bin"
install -m 755 stayawake "$HOME/.local/bin/stayawake"
"$HOME/.local/bin/stayawake"
```

If your shell can't find `stayawake` by name, add this line to your
`~/.zshrc` on macOS and open a new Terminal window:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

## MacPorts

An experimental [local Portfile](packaging/macports/sysutils/stayawake/Portfile)
is available for MacPorts users. Clone this repo, add the absolute path to
`packaging/macports` as a `file://` source above the default source in
`sources.conf`, and run `portindex` from that directory. Then run
`sudo port install stayawake` and `stayawake status`. See the
[MacPorts local repository guide](https://guide.macports.org/chunked/development.local-repositories.html).

## Run from the repo

```bash
git clone https://github.com/Gabriellvl/stayawake.git
cd stayawake
./stayawake buddy
./stayawake updates
```

To see both poses on your Mac, run `./stayawake on`, then `./stayawake off`.
These two commands change the system sleep setting and may prompt for your
administrator password. If an agent is running, wait until it finishes before
turning stayawake off.

From the checkout, `make install` installs to `~/.local/bin`. Set
`PREFIX` to use a different location.

## How it works

`stayawake` uses the version of Bash and `pmset` included with macOS.
Switching modes uses `sudo` and applies to all power profiles. The setting
persists after the command exits. Run `stayawake off` to restore normal
sleep behavior.

## Uninstall

Run `stayawake off` if you want normal sleep restored, then run
`make uninstall` from the checkout or remove `~/.local/bin/stayawake`.

## Platform support

macOS uses its built-in `pmset`. Linux uses `systemd-inhibit`, with a GNOME
`gsettings` fallback (see [Ubuntu and other Linux](#ubuntu-and-other-linux)).
CI tests both on `macos-latest` and `ubuntu-latest`. Windows, BSD, and other
systems still need their own sleep backends.

## License

[MIT](LICENSE)

## Whitney's bed

<details>
<summary><img src="docs/whitney-logo.png" width="26" alt=""> &nbsp; Peek in on Whitney</summary>

<p><img src="docs/whitney-asleep.png" width="680" alt="Whitney curled up asleep in the terminal"></p>

<details>
<summary>🐾 Wake Whitney</summary>

<p><img src="docs/whitney-awake.png" width="680" alt="Whitney standing up and on watch in the terminal"></p>

She’s on watch. Close this panel to let her go back to sleep.

</details>
</details>
