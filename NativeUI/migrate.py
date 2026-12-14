"""One-time, offline import from your own WoW SavedVariables directory."""
import re
import sys
from pathlib import Path


def migrate(folder):
    tables = []
    for addon in ("NativeSquareMinimap", "NativeUnitFrames", "NativeSwingTimer"):
        source = folder / (addon + ".lua")
        if not source.exists():
            continue
        key = addon + "DB"
        raw = source.read_text(encoding="utf-8-sig").strip()
        if not raw or re.fullmatch(key + r"\s*=\s*nil;?", raw):
            continue
        match = re.fullmatch(key + r"\s*=\s*(\{.*\})\s*;?", raw, re.S)
        if not match:
            raise ValueError(f"Unrecognized saved variables in {source}. No changes made.")
        tables.append(f'["{key}"] = {match[1]},')
    if not tables:
        raise ValueError("No legacy settings found. Check the account SavedVariables path.")
    target = folder / "NativeUI.lua"
    with target.open("x", encoding="utf-8") as output:
        output.write('NativeUIDB = { ["legacy"] = {\n' + "\n".join(tables) + "\n} }\n")
    print(f"Imported {len(tables)} tables into {target}. Original files preserved.")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit('Usage: python migrate.py "path to account SavedVariables folder"')
    try:
        migrate(Path(sys.argv[1]))
    except (ValueError, OSError) as exc:
        sys.exit(str(exc))
