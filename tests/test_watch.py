"""Exercise the watcher with synthetic videos, never personal media."""

import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "watch_fcp.sh"


def wait_for(predicate, timeout=35):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(0.2)
    raise AssertionError("Timed out waiting for the watcher")


class WatcherTests(unittest.TestCase):
    def test_usage_and_invalid_arguments(self):
        help_result = subprocess.run(["bash", str(SCRIPT), "--help"], capture_output=True, text=True)
        self.assertEqual(help_result.returncode, 0)
        self.assertIn("subfolders", help_result.stdout)
        invalid = subprocess.run(["bash", str(SCRIPT), "--not-an-option"], capture_output=True, text=True)
        self.assertNotEqual(invalid.returncode, 0)

    def test_recursive_conversion_collisions_and_invalid_input(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            watch_dir = root / "watched folder"
            nested = watch_dir / "nested"
            nested.mkdir(parents=True)
            hidden = watch_dir / ".hidden"
            hidden.mkdir()
            script = watch_dir / "watch_fcp.sh"
            shutil.copyfile(SCRIPT, script)
            fixture = root / "fixture.mov"
            subprocess.run(
                ["ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i",
                 "color=black:s=64x64:r=10:d=1", "-c:v", "mpeg4", str(fixture)],
                check=True,
            )
            with (root / "watch.log").open("w+") as log:
                process = subprocess.Popen(["bash", str(script)], stdout=log, stderr=log)
                try:
                    time.sleep(2)
                    self.assertIsNone(process.poll(), "Watcher exited during startup")
                    first = nested / "same name.MOV"
                    second = nested / "same name.MP4"
                    hidden_input = hidden / "inside.mov"
                    first_out = Path(str(first) + "_converted.mov")
                    second_out = Path(str(second) + "_converted.mov")
                    hidden_out = Path(str(hidden_input) + "_converted.mov")
                    shutil.copyfile(fixture, first)
                    shutil.copyfile(fixture, second)
                    shutil.copyfile(fixture, hidden_input)
                    wait_for(lambda: first_out.exists() and second_out.exists() and hidden_out.exists())
                    self.assertEqual(first.read_bytes(), fixture.read_bytes())
                    self.assertEqual(second.read_bytes(), fixture.read_bytes())
                    for output in (first_out, second_out, hidden_out):
                        codec = subprocess.check_output(
                            ["ffprobe", "-v", "error", "-select_streams", "v:0",
                             "-show_entries", "stream=codec_name", "-of", "csv=p=0", str(output)],
                            text=True,
                        ).strip()
                        self.assertEqual(codec, "h264")
                    prior = first_out.read_bytes()
                    os.utime(first, None)
                    time.sleep(2)
                    self.assertEqual(first_out.read_bytes(), prior)
                    invalid = nested / "invalid.mov"
                    invalid.write_bytes(b"not a video")
                    wait_for(lambda: "Conversion failed:" in (root / "watch.log").read_text())
                    self.assertFalse(Path(str(invalid) + "_converted.mov").exists())
                    self.assertEqual(invalid.read_bytes(), b"not a video")
                    self.assertEqual(list(nested.glob(".gpf-*")), [])
                except Exception:
                    log.flush()
                    log.seek(0)
                    print(log.read())
                    raise
                finally:
                    process.terminate()
                    try:
                        process.wait(timeout=10)
                    except subprocess.TimeoutExpired:
                        process.kill()
                        process.wait()
                        self.fail("Watcher did not stop after SIGTERM")


if __name__ == "__main__":
    unittest.main()
