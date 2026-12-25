#!/usr/bin/env python3
"""Assemble the standalone ApexNum ModuleScript from ordered source sections."""
import argparse
import json
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
source = root / "src"
parser = argparse.ArgumentParser()
parser.add_argument("--check", action="store_true", help="Fail if the standalone differs from its source")
parser.add_argument("--output", type=Path, default=root / "ApexNum.luau")
args = parser.parse_args()
names = json.loads((source / "manifest.json").read_text())
if len(names) != len(set(names)) or any(Path(name).name != name for name in names):
    sys.exit("Invalid source manifest")
if set(names) != {path.name for path in source.glob("*.luau.part")}:
    sys.exit("Source manifest does not cover all sections")
data = b"".join((source / name).read_bytes() for name in names)
if not data.startswith(b"--!strict\n--!optimize 2\n--!native\n") or not data.endswith(b"return (ApexNum :: any) :: API\n"):
    sys.exit("Incomplete standalone module")
if args.check:
    if not args.output.is_file() or args.output.read_bytes() != data:
        sys.exit("Standalone module is out of date; run tools/build.py")
    print(f"Verified {len(names)} ordered sections ({len(data)} bytes)")
else:
    args.output.write_bytes(data)
    print(f"Built {args.output.name} ({len(data)} bytes)")
