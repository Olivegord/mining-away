#!/usr/bin/env python3
"""Weather and day-night rules (src/Weather.lua) on the mock engine.

Checks the day order, the 20 s build-up before harm, shelter near the base,
storm damage growing with distance and telegraphed ion strikes. Not engine
QA: the look, the sound and real multiplayer need a Studio playtest.
"""
from pathlib import Path
import subprocess
import sys
import tempfile

from build import ROOT, module_bundle

luau = Path(sys.argv[1] if len(sys.argv) > 1 else "/private/tmp/drone-luau") / "luau"
source = (ROOT / "tests/mock-roblox.lua").read_text() + "\n" + module_bundle(("ToolRules", "Weather")) + "\n" + (ROOT / "tests/weather.integration.lua").read_text()
with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False) as f:
    f.write(source)
subprocess.run([str(luau), f.name], check=True)
