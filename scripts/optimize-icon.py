#!/usr/bin/env python3
"""Quantize generated icon PNGs to a 256-color palette to keep the .icns small."""

import os
import shutil
import sys

from PIL import Image


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: optimize-icon.py <source.iconset> <destination.iconset>")
        return 1

    source, destination = sys.argv[1], sys.argv[2]
    shutil.rmtree(destination, ignore_errors=True)
    os.makedirs(destination)

    for name in sorted(os.listdir(source)):
        if not name.endswith(".png"):
            continue
        image = Image.open(os.path.join(source, name)).convert("RGBA")
        image.quantize(colors=256, method=Image.FASTOCTREE).save(
            os.path.join(destination, name), optimize=True
        )

    print(f"✓ 图标 PNG 已量化: {destination}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
