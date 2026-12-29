#!/usr/bin/env python3
"""Generate crisp pixel-art RGBA PNG sprites for pyro-danmaku (pure Pillow).

Outputs under assets/sprites/:
  player.png         (32x32)
  enemy_drone.png    (24x24)
  enemy_turret.png   (32x32)
  boss_core.png      (64x64)
  bullet_player.png  (12x12)
  bullet_enemy.png   (12x12)
  explosion.png      (128x32 — 4 frames x 32x32)
"""

import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "sprites")


def make_player() -> Image.Image:
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Dark outline wings + nose
    d.polygon([(16, 2), (20, 12), (30, 22), (27, 25), (20, 22), (18, 27), (14, 27), (12, 22), (5, 25), (2, 22), (12, 12)],
              fill=(18, 24, 42, 255))
    # Blue wings
    d.polygon([(13, 13), (4, 22), (11, 21), (13, 19)], fill=(58, 134, 255, 255))
    d.polygon([(19, 13), (28, 22), (21, 21), (19, 19)], fill=(58, 134, 255, 255))
    d.line([(6, 22), (12, 16)], fill=(142, 202, 230, 255))
    d.line([(26, 22), (20, 16)], fill=(142, 202, 230, 255))
    # White fuselage
    d.polygon([(16, 4), (19, 14), (18, 25), (14, 25), (13, 14)], fill=(224, 251, 252, 255))
    # Cockpit
    d.rectangle([15, 11, 17, 16], fill=(0, 180, 216, 255))
    d.point((15, 11), fill=(255, 255, 255, 255))
    # Thrusters
    d.rectangle([13, 26, 14, 30], fill=(255, 183, 3, 255))
    d.rectangle([18, 26, 19, 30], fill=(255, 183, 3, 255))
    d.rectangle([15, 26, 17, 29], fill=(255, 243, 176, 255))
    return im


def make_enemy_drone() -> Image.Image:
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(12, 2), (22, 9), (18, 19), (12, 22), (6, 19), (2, 9)], fill=(16, 22, 34, 255))
    d.polygon([(12, 4), (20, 10), (17, 17), (12, 20), (7, 17), (4, 10)], fill=(78, 205, 196, 255))
    d.polygon([(12, 7), (16, 11), (12, 16), (8, 11)], fill=(29, 53, 87, 255))
    d.rectangle([10, 11, 14, 14], fill=(255, 77, 109, 255))
    d.point((11, 11), fill=(255, 255, 255, 255))
    return im


def make_enemy_turret() -> Image.Image:
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Octagon hull
    pts = [(10, 3), (22, 3), (29, 10), (29, 22), (22, 29), (10, 29), (3, 22), (3, 10)]
    d.polygon(pts, fill=(24, 28, 40, 255))
    inner = [(11, 5), (21, 5), (27, 11), (27, 21), (21, 27), (11, 27), (5, 21), (5, 11)]
    d.polygon(inner, fill=(255, 190, 11, 255))
    # Armored ring
    d.rectangle([9, 9, 23, 23], fill=(43, 45, 66, 255))
    d.rectangle([11, 11, 21, 21], fill=(255, 123, 84, 255))
    # Twin barrels pointing down
    d.rectangle([10, 22, 13, 31], fill=(108, 117, 125, 255))
    d.rectangle([19, 22, 22, 31], fill=(108, 117, 125, 255))
    # Core highlight
    d.ellipse([13, 13, 19, 19], fill=(255, 243, 176, 255))
    return im


def make_boss_core() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Wing pylons
    d.polygon([(32, 6), (60, 18), (62, 38), (48, 52), (32, 58), (16, 52), (2, 38), (4, 18)],
              fill=(20, 12, 28, 255))
    d.polygon([(6, 20), (20, 18), (22, 42), (8, 36)], fill=(120, 20, 62, 255))
    d.polygon([(58, 20), (44, 18), (42, 42), (56, 36)], fill=(120, 20, 62, 255))
    # Center armor chassis
    d.polygon([(32, 10), (46, 22), (44, 46), (32, 54), (20, 46), (18, 22)], fill=(255, 0, 110, 255))
    d.polygon([(32, 14), (42, 24), (40, 42), (32, 48), (24, 42), (22, 24)], fill=(43, 45, 66, 255))
    # Glowing core ring
    d.ellipse([21, 21, 43, 43], fill=(255, 77, 109, 255))
    d.ellipse([25, 25, 39, 39], fill=(255, 190, 11, 255))
    d.ellipse([28, 28, 36, 36], fill=(255, 255, 255, 255))
    # Cannon emitters
    d.rectangle([10, 36, 16, 50], fill=(141, 153, 174, 255))
    d.rectangle([48, 36, 54, 50], fill=(141, 153, 174, 255))
    return im


def make_bullet_player() -> Image.Image:
    im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([3, 1, 8, 10], fill=(58, 134, 255, 255))
    d.rectangle([4, 2, 7, 9], fill=(142, 202, 230, 255))
    d.rectangle([5, 3, 6, 8], fill=(255, 255, 255, 255))
    return im


def make_bullet_enemy() -> Image.Image:
    im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, 10, 10], fill=(255, 0, 110, 255))
    d.ellipse([2, 2, 9, 9], fill=(255, 77, 109, 255))
    d.ellipse([4, 4, 7, 7], fill=(255, 255, 255, 255))
    return im


def make_explosion_sheet() -> Image.Image:
    # 4 frames x 32x32
    sheet = Image.new("RGBA", (128, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(sheet)
    # Frame 0: hot white flash
    d.ellipse([8, 8, 24, 24], fill=(255, 255, 255, 255))
    d.ellipse([12, 12, 20, 20], fill=(255, 243, 176, 255))
    # Frame 1: expanding fireball
    ox = 32
    d.ellipse([ox + 4, 4, ox + 28, 28], fill=(255, 77, 109, 255))
    d.ellipse([ox + 7, 7, ox + 25, 25], fill=(255, 183, 3, 255))
    d.ellipse([ox + 11, 11, ox + 21, 21], fill=(255, 255, 255, 255))
    # Frame 2: smoke ring
    ox = 64
    d.ellipse([ox + 2, 2, ox + 30, 30], fill=(255, 123, 84, 220))
    d.ellipse([ox + 8, 8, ox + 24, 24], fill=(50, 42, 46, 180))
    # Frame 3: dissipating embers
    ox = 96
    for (ex, ey, er, col) in [
        (6, 8, 2, (255, 183, 3, 200)),
        (24, 10, 2, (255, 123, 84, 180)),
        (10, 23, 3, (120, 90, 90, 140)),
        (22, 22, 2, (255, 243, 176, 180)),
        (16, 14, 2, (255, 77, 109, 130)),
    ]:
        d.ellipse([ox + ex - er, ey - er, ox + ex + er, ey + er], fill=col)
    return sheet


SPRITES = {
    "player.png": make_player,
    "enemy_drone.png": make_enemy_drone,
    "enemy_turret.png": make_enemy_turret,
    "boss_core.png": make_boss_core,
    "bullet_player.png": make_bullet_player,
    "bullet_enemy.png": make_bullet_enemy,
    "explosion.png": make_explosion_sheet,
}


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for fn, builder in SPRITES.items():
        im = builder()
        path = os.path.join(OUT_DIR, fn)
        im.save(path, "PNG")
        print(f"OK {fn:18s} {im.size[0]}x{im.size[1]}  {os.path.getsize(path):5d}B")


if __name__ == "__main__":
    main()
