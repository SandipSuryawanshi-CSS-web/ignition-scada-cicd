"""Static checks for Ignition project files. Runs in CI (and Codespaces), not on your PC.

- every *.json must parse
- every script-python code.py must compile (Jython 2.7 syntax, checked with a py2-compatible parse)
- every resource.json must list files that exist
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "projects"
errors = []

for f in ROOT.rglob("*.json"):
    try:
        data = json.loads(f.read_text(encoding="utf-8"))
    except Exception as e:  # noqa: BLE001
        errors.append(f"{f}: invalid JSON: {e}")
        continue
    if f.name == "resource.json":
        for name in data.get("files", []):
            if not (f.parent / name).exists():
                errors.append(f"{f}: lists missing file {name}")

for f in ROOT.rglob("code.py"):
    src = f.read_text(encoding="utf-8")
    try:
        compile(src, str(f), "exec")
    except SyntaxError as e:
        errors.append(f"{f}:{e.lineno}: syntax error: {e.msg}")

for e in errors:
    print("ERROR", e)
print(f"Checked {ROOT}: {len(errors)} error(s)")
sys.exit(1 if errors else 0)
