"""Run the actual Bash CLI with a pseudo-terminal and isolated audio players."""

import errno
import fcntl
import os
from pathlib import Path
import pty
import select
import shutil
import signal
import struct
import subprocess
import tempfile
import termios
import time
import unittest
import wave


ROOT = Path(__file__).resolve().parents[1]
CLI = ROOT / "stayawake"
HIDE, SHOW, UP, BELL = b"\x1b[?25l", b"\x1b[?25h", b"\x1b[12A", b"\a"


class WhitneyTests(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.home = Path(scratch.name)
        self.bin = self.home / "bin"
        self.bin.mkdir()
        # Exclude host audio players and real power backends.
        for command in ("cat", "dirname", "mkdir", "grep", "rm", "sleep", "stty"):
            (self.bin / command).symlink_to(shutil.which(command))
        self.log = self.home / "player.log"
        self.env = dict(HOME=scratch.name, PATH=str(self.bin), TERM="xterm-256color",
                        STAYAWAKE_OS="Linux", STAYAWAKE_NO_UPDATE_CHECK="1",
                        PLAYER_LOG=str(self.log))

    def cli(self, command, **env):
        return subprocess.check_output([CLI, command], env={**self.env, **env}, timeout=10)

    def sprite(self, pose):
        return subprocess.check_output(
            ["/bin/bash", "-c", 'source "$1"; buddy_sprite "$2"', "_", CLI, pose],
            env=self.env,
        )

    def terminal(self, command, interrupt=False, rows=24, cols=80, **env):
        master, slave = pty.openpty()
        self.addCleanup(os.close, master)
        fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", rows, cols, 0, 0))
        try:
            proc = subprocess.Popen([CLI, command], stdin=subprocess.DEVNULL, stdout=slave,
                                    stderr=slave, env={**self.env, **env}, start_new_session=True)
        finally:
            os.close(slave)
        data = bytearray()
        deadline = time.monotonic() + 15
        try:
            while True:
                readable, _, _ = select.select([master], [], [], max(0, deadline - time.monotonic()))
                self.assertTrue(readable, "CLI timed out in the terminal")
                try:
                    block = os.read(master, 65536)
                except OSError as error:
                    if error.errno != errno.EIO:
                        raise
                    break
                if not block:
                    break
                data.extend(block)
                if interrupt and UP in data:
                    # Ctrl-C sends SIGINT to the foreground process group.
                    os.killpg(proc.pid, signal.SIGINT)
                    interrupt = False
            return proc.wait(timeout=3), bytes(data)
        finally:
            if proc.poll() is None:
                os.killpg(proc.pid, signal.SIGKILL)
                proc.wait()

    def player(self, name):
        path = self.bin / name
        path.write_text('#!/bin/bash\n'
                        '[[ $# == 1 && -f $1 ]] || exit 2\n'
                        'printf "%s|%s\\n" "${0##*/}" "$1" >> "$PLAYER_LOG"\n'
                        '[[ ${FAIL_PLAYER:-} != "${0##*/}" ]]\n')
        path.chmod(0o755)
        return path

    def clip(self, path):
        path.parent.mkdir(parents=True, exist_ok=True)
        with wave.open(str(path), "wb") as out:
            out.setparams((1, 2, 8000, 0, "NONE", "not compressed"))
            out.writeframes(b"\0\0" * 8)
        return path

    def unit(self):
        (self.bin / "systemctl").symlink_to(ROOT / "tests/stubs/systemctl")
        unit = self.home / ".config/systemd/user/stayawake.service"
        unit.parent.mkdir(parents=True)
        unit.touch()
        self.env.update(STUB_SYSTEMD="1", STUB_DIR=str(self.home), STUB_LOG=str(self.home / "unit.log"))

    def test_frame_canvas_and_palette(self):
        poses = [self.sprite("walk" + str(i)) for i in range(1, 5)]
        self.assertEqual(len(set(poses)), 4)
        for pose in poses + [self.sprite("awake")]:
            rows = pose.splitlines()
            self.assertEqual((max(map(len, rows)), len(rows)), (48, 24))
            self.assertRegex(pose, rb"\A[ #+.=\-\n]+\Z")

    def test_plain_output(self):
        awake = self.sprite("awake")
        self.assertEqual(self.cli("walk"), awake)
        for options in ({"TERM": "dumb"}, {"NO_COLOR": ""}):
            code, data = self.terminal("walk", **options)
            self.assertEqual(code, 0)
            self.assertEqual(data.replace(b"\r\n", b"\n"), awake)
        code, data = self.terminal("walk", cols=50)
        self.assertEqual(code, 0)
        self.assertNotIn(HIDE, data)
        self.assertNotIn(UP, data)

    def test_walk_and_interrupt(self):
        code, data = self.terminal("walk")
        self.assertEqual(code, 0)
        self.assertEqual(data.count(UP), 8)
        self.assertEqual(data.count(HIDE), 1)
        self.assertTrue(data.endswith(SHOW))
        code, data = self.terminal("walk", interrupt=True)
        self.assertEqual(code, 130)
        self.assertLess(data.count(UP), 8)
        self.assertTrue(data.endswith(SHOW))

    def test_on_walks_then_stands_watch(self):
        self.unit()
        code, data = self.terminal("on")
        self.assertEqual(code, 0)
        self.assertEqual(data.count(UP), 8)
        self.assertTrue(data.endswith(SHOW + "Whitney · on watch\r\n".encode()))
        output = self.cli("on")
        self.assertTrue(output.endswith(self.sprite("awake") + "Whitney · on watch\n".encode()))
        self.assertNotIn(b"\x1b", output)

    def test_sound_is_opt_in_for_on_and_off(self):
        self.unit()
        self.player("paplay")
        self.env["STAYAWAKE_BARK"] = str(self.clip(self.home / "custom.wav"))
        for action in ("on", "off"):
            self.assertNotIn(BELL, self.cli(action))
        self.assertFalse(self.log.exists())
        for action in ("on", "off", "status", "buddy", "walk"):
            self.cli(action, STAYAWAKE_SOUND="1")
        self.assertEqual(len(self.log.read_text().splitlines()), 2)

    def test_platform_player_order_and_custom_override(self):
        default_pool = self.home / ".config/stayawake/barks"
        self.clip(default_pool / "kennel.wav")
        custom = str(self.clip(self.home / "my bark.wav"))
        for name in ("aplay", "paplay", "pw-play", "afplay"):
            self.player(name)
        for os_name, name in (("Darwin", "afplay"), ("Linux", "pw-play"),
                              ("Linux", "paplay"), ("Linux", "aplay")):
            self.log.write_text("")
            data = self.cli("bark", STAYAWAKE_OS=os_name, STAYAWAKE_BARK=custom)
            self.assertIn(b"| WOOF |", data)
            self.assertIn(b"!!", data)
            self.assertNotIn(BELL, data)
            self.assertEqual(self.log.read_text(), f"{name}|{custom}\n")
            (self.bin / name).unlink()

    def test_directory_and_player_failure(self):
        pool = self.home / ".config/stayawake/barks"
        clips = {self.clip(pool / name) for name in ("one.wav", "two paws.wav")}
        (pool / "directory.wav").mkdir()
        (pool / "ignored.txt").touch()
        self.player("afplay")
        for _ in range(2):
            data = self.cli("bark", STAYAWAKE_OS="Darwin")
            self.assertNotIn(BELL, data)
            path = Path(self.log.read_text().splitlines()[-1].split("|")[1])
            self.assertIn(path, clips)
            path.unlink()
            clips.remove(path)
        self.clip(pool / "linux.wav")
        self.player("pw-play")
        self.player("paplay")
        data = self.cli("bark", FAIL_PLAYER="pw-play")
        self.assertNotIn(BELL, data)
        self.assertEqual(self.log.read_text().splitlines()[-1], f"paplay|{pool / 'linux.wav'}")

    def test_bell_fallback(self):
        env = {"STAYAWAKE_BARK": str(self.home / "missing.wav")}
        self.assertTrue(self.cli("bark", **env).endswith(BELL))
        self.clip(Path(env["STAYAWAKE_BARK"]))
        self.assertTrue(self.cli("bark", **env).endswith(BELL))
        self.player("afplay")
        self.assertTrue(self.cli("bark", STAYAWAKE_OS="Darwin", FAIL_PLAYER="afplay", **env).endswith(BELL))

    def test_bundled_recording(self):
        clip = ROOT / "docs/sounds/bark.wav"
        self.assertLess(clip.stat().st_size, 100_000)
        with wave.open(str(clip), "rb") as wav:
            self.assertEqual((wav.getnchannels(), wav.getsampwidth(), wav.getcomptype()), (1, 2, "NONE"))
            self.assertGreater(wav.getnframes(), 0)
        self.player("aplay")
        self.assertNotIn(BELL, self.cli("bark"))
        self.assertEqual(Path(self.log.read_text().strip().split("|")[1]).read_bytes(), clip.read_bytes())


if __name__ == "__main__":
    unittest.main()
