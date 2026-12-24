#!/usr/bin/env python3
"""Regenerate the Windows icon and installer artwork from the project icon.

    python3 installer/windows/make_assets.py /path/to/godot

Godot renders icon.svg at every icon size (so small sizes stay crisp), then
Pillow assembles icon.ico and draws the NSIS welcome and header bitmaps.
The outputs are committed, so this only needs to run when the art changes.
"""
import os
import random
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
FONT = os.path.join(ROOT, "Assets", "fonts", "BarlowCondensed-Bold.ttf")
FONT_SEMI = os.path.join(ROOT, "Assets", "fonts", "BarlowCondensed-SemiBold.ttf")
FONT_BODY = os.path.join(ROOT, "Assets", "fonts", "Barlow-Regular.ttf")
ICON_SIZES = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]

# From Scripts/core/Palette.gd: NIGHT_NAVY, DUSK_TOP, POSTER_WHITE, MEDAL_GOLD, TEXT_DIM and RAMP.
NAVY = (11, 20, 48)
NAVY_DEEP = (6, 11, 34)
WHITE = (244, 238, 220)
GOLD = (245, 200, 76)
DIM = (184, 192, 210)
RAMP = [(226, 58, 58), (240, 138, 43), (245, 212, 74), (79, 203, 142), (56, 182, 224), (106, 92, 230)]

RENDER_SCRIPT = """extends SceneTree
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var svg := FileAccess.get_file_as_string(args[0])
	for s in args.slice(2):
		var img := Image.new()
		img.load_svg_from_string(svg, float(s) / 128.0)
		img.save_png(args[1].path_join("icon_%s.png" % s))
	quit()
"""


def render_icons(godot, out_dir, sizes):
    script = os.path.join(out_dir, "render_icon.gd")
    with open(script, "w") as f:
        f.write(RENDER_SCRIPT)
    subprocess.run(
        [godot, "--headless", "-s", script, "--",
         os.path.join(ROOT, "icon.svg"), out_dir] + [str(s) for s in sizes],
        check=True, cwd=out_dir, stdout=subprocess.DEVNULL)
    return {s: Image.open(os.path.join(out_dir, "icon_%d.png" % s)).convert("RGBA") for s in sizes}


def background(w, h):
    """Night navy, a shade deeper at the foot, with a fine print grain."""
    img = Image.new("RGBA", (w, h))
    px = img.load()
    rng = random.Random(7)
    for y in range(h):
        t = y / max(1, h - 1)
        base = [NAVY[i] + (NAVY_DEEP[i] - NAVY[i]) * t for i in range(3)]
        for x in range(w):
            g = rng.uniform(-2.5, 2.5)
            px[x, y] = tuple(int(max(0, min(255, c + g))) for c in base) + (255,)
    return img


def spaced(d, xy, text, font, fill, spacing, anchor="m"):
    """Letterspaced text centred on xy (anchor "m") or starting at it (anchor "l")."""
    widths = [font.getlength(ch) for ch in text]
    total = sum(widths) + spacing * (len(text) - 1)
    x = xy[0] - total / 2 if anchor == "m" else xy[0]
    for ch, w in zip(text, widths):
        d.text((x, xy[1]), ch, font=font, fill=fill, anchor="lm")
        x += w + spacing


def ramp_rule(img, y, x0, x1, height=2):
    """The prismatic ramp as a thin rule, always seen whole."""
    d = ImageDraw.Draw(img)
    n = len(RAMP)
    for x in range(int(x0), int(x1)):
        t = (x - x0) / max(1, x1 - x0 - 1) * (n - 1)
        i = min(n - 2, int(t))
        f = t - i
        c = tuple(int(RAMP[i][k] + (RAMP[i + 1][k] - RAMP[i][k]) * f) for k in range(3))
        d.line([(x, y), (x, y + height - 1)], fill=c + (255,))


def welcome(icons):
    w, h = 164, 314
    img = background(w, h)
    icon = icons[96]
    img.alpha_composite(icon, ((w - icon.width) // 2, 30))
    d = ImageDraw.Draw(img)
    spaced(d, (w / 2, 152), "ISLES OF", ImageFont.truetype(FONT_SEMI, 13), WHITE + (255,), 4)
    spaced(d, (w / 2, 176), "RESISTANCE", ImageFont.truetype(FONT, 27), WHITE + (255,), 1)
    ramp_rule(img, 196, 30, w - 30)
    spaced(d, (w / 2, 212), "THE LANTERN STRAIT", ImageFont.truetype(FONT_SEMI, 9), GOLD + (255,), 2)
    body = ImageFont.truetype(FONT_BODY, 10)
    for i, line in enumerate(["A turn-based", "air defense campaign"]):
        d.text((w / 2, 266 + i * 13), line, font=body, fill=DIM + (255,), anchor="mm")
    return img.convert("RGB")


def header(icons):
    w, h = 150, 57
    img = background(w, h)
    icon = icons[40]
    img.alpha_composite(icon, (8, (h - icon.height) // 2))
    d = ImageDraw.Draw(img)
    spaced(d, (56, 20), "ISLES OF", ImageFont.truetype(FONT_SEMI, 10), WHITE + (255,), 3, anchor="l")
    spaced(d, (56, 36), "RESISTANCE", ImageFont.truetype(FONT, 17), WHITE + (255,), 0.5, anchor="l")
    ramp_rule(img, 48, 56, 140, 1)
    return img.convert("RGB")


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    with tempfile.TemporaryDirectory() as tmp:
        icons = render_icons(os.path.abspath(sys.argv[1]), tmp, ICON_SIZES)
        big = icons[256]
        big.save(os.path.join(HERE, "icon.ico"), format="ICO",
                 sizes=[(s, s) for s in ICON_SIZES],
                 append_images=[icons[s] for s in ICON_SIZES if s != 256])
        welcome(icons).save(os.path.join(HERE, "welcome.bmp"))
        header(icons).save(os.path.join(HERE, "header.bmp"))
    print("wrote icon.ico, welcome.bmp, header.bmp to", HERE)


if __name__ == "__main__":
    main()
