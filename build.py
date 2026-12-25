#!/usr/bin/env python3
"""Build the current CEServer-KSU module from the official 7.7 archive."""
from pathlib import Path
import runpy

if __name__ == "__main__":
    runpy.run_path(str(Path(__file__).resolve().parent / "ksu-ceserver" / "build.py"), run_name="__main__")
