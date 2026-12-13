"""Verify official authoring in a disposable Git checkout, never in a player checkout."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
PROJECT = "the-allotment-garden-world-v-02"
AUTHORED = Path(PROJECT) / "data/items/catalog.authored.v1.json"


def run(out):
    out = out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="allotment-official-creator-") as temporary:
        root = Path(temporary)
        project = root / PROJECT
        shutil.copytree(ROOT / PROJECT, project, ignore=shutil.ignore_patterns(".godot", "*.tmp", "*.lock"))
        # Record the real authoring file in Git, then exercise actual production paths.
        subprocess.run(["git", "init", "-q", str(root)], check=True)
        subprocess.run(["git", "-C", str(root), "add", str(AUTHORED)], check=True)
        baseline = json.loads((root / AUTHORED).read_text())
        base_catalog = (project / "data/items/catalog.v1.json").read_bytes()
        env = dict(os.environ)
        for key, folder in [("HOME", "home"), ("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"), ("XDG_CACHE_HOME", "cache")]:
            path = root / folder
            path.mkdir()
            env[key] = str(path)

        def godot(label, *args):
            log = out / (label + ".log")
            with log.open("w") as stream:
                result = subprocess.run(["godot", "--headless", "--path", str(project), *args], env=env, stdout=stream, stderr=subprocess.STDOUT, timeout=120)
            text = log.read_text()
            if result.returncode or "SCRIPT ERROR" in text or (label not in {"import", "export"} and "PASS" not in text):
                raise RuntimeError(f"{label} failed; see {log}\n{text[-6000:]}")
            print(label, "PASS", flush=True)

        godot("import", "--editor", "--import", "--quit")
        godot("official-write", "--script", "tests/verify_official_creator.gd", "--", "write")
        # Capture authoring evidence before read mode also exercises legacy migration.
        authored = root / AUTHORED
        saved = json.loads(authored.read_text())
        for item_id, record in baseline["items"].items():
            if item_id != "bench":
                assert saved["items"][item_id] == record, f"Unrelated record changed: {item_id}"
        assert (project / "data/items/catalog.v1.json").read_bytes() == base_catalog
        shutil.copyfile(authored, out / "catalog.authored.v1.json")
        diff = subprocess.check_output(["git", "-C", str(root), "diff", "--", str(AUTHORED)], text=True)
        assert str(AUTHORED) in diff and "Honey pillar candle" in diff and "Rose pillar candle" in diff
        (out / "tracked-catalog.diff").write_text(diff)
        godot("official-read", "--script", "tests/verify_official_creator.gd", "--", "read")
        pack = root / "official-creator.pck"
        godot("export", "--export-pack", "Windows Desktop", str(pack))
        export_check = root / "verify_export.gd"
        export_check.write_text('''extends SceneTree
const Store = preload("res://features/market/market_store.gd")
func _initialize():
    var store = Store.new()
    assert(not Store.Catalog.official.is_empty())
    assert(store.save_design(Store.Catalog.official.values()[0]).is_empty())
    assert(store.last_error.contains("exported builds"),store.last_error)
    print("PASS exported pack reads official items and explicitly refuses official saves")
    quit()
''')
        godot("export-save-limitation", "--main-pack", str(pack), "--script", str(export_check))
        # Existing creator test runs against an independent profile and catalog fixture.
        authored.write_text(json.dumps(baseline))
        for suite in ["verify_item_editor", "verify_creator_scale", "verify_workshop", "verify_water_light", "verify_living_sites"]:
            for key, folder in [("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"), ("XDG_CACHE_HOME", "cache")]:
                path = root / (suite + "-" + folder)
                path.mkdir()
                env[key] = str(path)
            godot(suite, "--script", "tests/" + suite + ".gd")
            authored.write_text(json.dumps(baseline))
        print("PASS tracked catalog diff, unchanged base catalog and preserved unrelated authored records", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    run(parser.parse_args().out)
