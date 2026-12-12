"""Build a standalone, unsigned Windows playtest from a committed game revision."""
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[2]
GAME = "the-allotment-garden-world-v-02"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--template", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    if args.template.name != "windows_release_x86_64.exe" or not args.template.is_file():
        parser.error("Supply the official matching 64-bit Windows release template")
    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    if not version.startswith("4.7.2.stable"):
        parser.error("This playtest uses Godot 4.7.2 stable")
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    name = "Eden-" + revision[:8]
    args.out.mkdir(parents=True, exist_ok=True)
    destination = args.out / (name + ".zip")
    if destination.exists():
        parser.error("Preview exists. Choose a new output directory.")
    with tempfile.TemporaryDirectory() as temporary:
        root = Path(temporary)
        project = root / "game"
        source = root / "source.zip"
        subprocess.run(["git", "archive", "--format=zip", "-o", source,
                        revision + ":" + GAME], cwd=ROOT, check=True)
        with zipfile.ZipFile(source) as archive:
            archive.extractall(project)
        config = project / "project.godot"
        text = config.read_text(encoding="utf-8")
        if text.count("[application]") != 1 or "custom_user_dir" in text:
            raise ValueError("Review preview save isolation for this project configuration")
        folder = "The Allotment Preview " + revision[:8]
        settings = f'[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="{folder}"'
        config.write_text(text.replace("[application]", settings), encoding="utf-8")
        preset = project / "export_presets.cfg"
        text = preset.read_text(encoding="utf-8")
        template = args.template.resolve().as_posix()
        preset.write_text(text.replace('custom_template/release=""',
                                       f'custom_template/release="{template}"'), encoding="utf-8")
        player = root / name
        player.mkdir()
        command = [args.godot, "--headless", "--path", project]
        subprocess.run(command + ["--import"], check=True)
        subprocess.run(command + ["--export-release", "Windows Desktop", player / "Eden.exe"], check=True)
        for file in ["Eden.exe", "Eden.pck"]:
            if not (player / file).stat().st_size:
                raise ValueError("Empty export file " + file)
        shutil.copy(project / "CREDITS.md", player)
        shutil.copytree(project / "assets/third_party/licenses", player / "licenses")
        shutil.copy(ROOT / "distribution/GODOT-LICENSE.txt", player)
        (player / "START HERE.txt").write_text(
            f"The Allotment | Windows x64 playtest {revision}\nGodot {version}\n\n"
            "Extract the entire ZIP to a new folder. Run Eden.exe beside Eden.pck.\n"
            "This unsigned preview has no installer or updater. Create a test profile.\n"
            f"Preview data lives under %APPDATA%\\{folder}.\n"
            "Leave your regular game and saves in place. To switch back, close the\n"
            "preview and start your usual game. No progress transfers automatically.\n\n"
            "Click ground to walk or double-click to run. Right-drag to turn.\n"
            "Use Market to decorate the inner circle. Click Done after planting.\n"
            "Click a stem or seed spot to water, inspect or transplant it.\n"
            "Cycle Garden lighting through day, night and clock. Try Lantern.\n",
            encoding="utf-8")
        with zipfile.ZipFile(destination, "x", zipfile.ZIP_DEFLATED) as archive:
            for file in sorted(player.rglob("*")):
                if file.is_file():
                    archive.write(file, file.relative_to(root))
        print(destination)


if __name__ == "__main__":
    main()
