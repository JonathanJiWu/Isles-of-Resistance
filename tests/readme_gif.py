#!/usr/bin/env python3
"""Assemble the README's raid clip from the frames tests/readme_shots.gd records.

    python3 tests/readme_gif.py <frames_dir> <out.gif> [x0 y0 x1 y1]

Each frame is named f<index>_<milliseconds>.png; the clip keeps their timing, cropped to the
box (default: northern Taiwan as Missile Night frames it), each frame with its own palette.
"""
import os
import re
import sys

from PIL import Image

BOX = (420, 240, 1260, 712)


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    src, out = sys.argv[1], sys.argv[2]
    box = tuple(int(v) for v in sys.argv[3:7]) if len(sys.argv) >= 7 else BOX
    names = sorted(n for n in os.listdir(src) if re.match(r"f\d+_\d+\.png$", n))
    if not names:
        sys.exit("no frames in " + src)
    times = [int(re.match(r"f\d+_(\d+)\.png$", n).group(1)) for n in names]
    frames = [Image.open(os.path.join(src, n)).convert("RGB").crop(box) for n in names]
    # A palette per frame keeps small, rare colours (the foundry's magenta, an intercept's green);
    # the board hardly changes between frames, so the palettes hardly do either.
    quantized = [f.quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE) for f in frames]
    durations = [max(40, times[i + 1] - times[i]) for i in range(len(times) - 1)] + [1200]
    quantized[0].save(out, save_all=True, append_images=quantized[1:], duration=durations, loop=0, optimize=True)
    print("wrote %s: %d frames, %.1f s, %d KB" % (out, len(frames), sum(durations) / 1000.0, os.path.getsize(out) // 1024))


if __name__ == "__main__":
    main()
