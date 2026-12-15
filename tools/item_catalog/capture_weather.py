"""Capture real weather renders with isolated user data on an existing display."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

from .catalog import PROJECT


def capture(out):
    if not os.environ.get("DISPLAY"):
        raise RuntimeError("An OpenGL-capable display is required; this is not a headless rendering assertion.")
    out = Path(out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="allotment-weather-capture-") as temporary:
        base = Path(temporary)
        env = dict(os.environ)
        for variable, folder in [("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"), ("XDG_CACHE_HOME", "cache")]:
            path = base / folder
            path.mkdir()
            env[variable] = str(path)
        log = out / "capture.log"
        with log.open("w") as stream:
            result = subprocess.run([
                "godot", "--path", str(PROJECT), "--rendering-method", "gl_compatibility",
                "--audio-driver", "Dummy", "--resolution", "1280x720",
                "--script", "tests/capture_weather.gd",
            ], env=env, stdout=stream, stderr=subprocess.STDOUT, timeout=240)
        content = log.read_text()
        if result.returncode or any(token in content for token in ("SCRIPT ERROR", "SHADER ERROR", "Shader compilation failed")) or "PASS actual Compatibility" not in content:
            raise RuntimeError(f"Weather capture failed; see {log}\n{content[-4000:]}")
        names = ["weather-clear.png", "weather-rain.png", "weather-rain-moving.png", "weather-panel.png"]
        for name in names:
            sources = list(base.rglob(name))
            if len(sources) != 1:
                raise RuntimeError(f"Missing or ambiguous real capture: {name}")
            shutil.copyfile(sources[0], out / name)
        print("PASS isolated real weather renders: " + ", ".join(names), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    capture(parser.parse_args().out)
