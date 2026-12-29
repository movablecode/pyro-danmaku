#!/usr/bin/env python3
"""Package pyro-danmaku into dist/danmaku.pak (Pyro ZIP plugin format)."""

import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "dist")
OUT_PAK = os.path.join(OUT_DIR, "danmaku.pak")

INCLUDE_FILES = ("pyro-plugin.moon", "init.lua", "README.md", "CHANGELOG.md", "LICENSE")
INCLUDE_DIRS = ("game", "assets")
SKIP_EXTS = (".pyc", ".log", ".wav")


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    count = 0
    with zipfile.ZipFile(OUT_PAK, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for rel in INCLUDE_FILES:
            full = os.path.join(ROOT, rel)
            if os.path.isfile(full):
                zf.write(full, rel)
                count += 1
        for d in INCLUDE_DIRS:
            base = os.path.join(ROOT, d)
            if not os.path.isdir(base):
                continue
            for dirpath, _, filenames in os.walk(base):
                for fn in sorted(filenames):
                    if fn.endswith(SKIP_EXTS):
                        continue
                    full = os.path.join(dirpath, fn)
                    rel = os.path.relpath(full, ROOT).replace(os.sep, "/")
                    zf.write(full, rel)
                    count += 1
    print(f"Packed {count} files -> {OUT_PAK} ({os.path.getsize(OUT_PAK)} bytes)")


if __name__ == "__main__":
    main()
