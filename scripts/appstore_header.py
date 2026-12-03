#!/usr/bin/env python3
"""App Store product page header for TrimrPix for iOS (#105), 3840 x 1646.

One idea for someone who has never seen the app: the photo stays, the file does
not. A single drawn photo rests above a gauge whose cells are mostly empty, with
a lime mark on the photo's own corner. One photo, one gauge, no second copy and
no crop, because the app replaces the original in place and never touches the
picture's dimensions.

The gauge is cells rather than a filled track. A track with a marker at the
boundary reads as a scrubber or a slider, which on a photo app would point at
video, and a first pass had exactly that. Cells cannot be dragged, so they read
as an amount.

Drawn rather than screenshotted, so it stays sharp at 4K, and free of text, so
one image serves every store language.

Safe area from Apple's creative assets specifications: 1646 x 661 at x 1097,
y 493. Everything that has to be seen sits inside it. The ground, the glow and
the faint cards beyond it may be cropped away on any device without costing the
picture anything.

    python3 scripts/appstore_header.py            # appstore/header/header.png
    python3 scripts/appstore_header.py --guides   # draws the safe area, for review

Needs Pillow, which the hub's virtual environment has:

    /path/to/iamjarl-strategy/.venv/bin/python scripts/appstore_header.py

No fonts and no text, so the render is the same on any machine with Pillow.
"""
from __future__ import annotations

import argparse
import os

from PIL import Image, ImageDraw, ImageFilter

W, H = 3840, 1646
SAFE = (1097, 493, 2743, 1154)  # x0, y0, x1, y1

# The light identity of appstore/screenshots/README.md, in use since 1.5.2.
GROUND = (0xF1, 0xF0, 0xF6)
TEXT = (0x1C, 0x1B, 0x22)
OLIVE = (0x4A, 0x59, 0x00)
LIME = (0xD0, 0xFF, 0x00)
WHITE = (0xFF, 0xFF, 0xFF)

# The subject, centred in the safe area. The card's height and the gauge below it
# have to clear the safe area's 661 px, so the card is 16:9 rather than taller.
CARD_W, CARD_H = 896, 504
CARD_RADIUS = 40
GAP = 40
BAR_H = 56
BAR_CELLS = 14
BAR_GAP = 10
BAR_FILL = 0.38  # how much of the gauge the compressed file still takes
BADGE = 108
BADGE_INSET = 70  # keeps the badge inside the card's rounded corner
GLOW_ALPHA = 0.16  # the poster set's olive haze, so the ground reads as soft sage

SS = 2  # supersampling for the drawn subject


def mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def ground() -> Image.Image:
    """Flat brand ground with the poster set's olive glow behind the subject."""
    img = Image.new("RGB", (W, H), GROUND)
    cx, cy = W / 2, (SAFE[1] + SAFE[3]) / 2
    radius = 1700
    # Built small and scaled up: a radial falloff needs no per-pixel work at 4K.
    small = Image.new("L", (W // 20, H // 20), 0)
    px = small.load()
    for y in range(small.height):
        for x in range(small.width):
            dx = (x * 20 - cx) / radius
            dy = (y * 20 - cy) / radius
            d = (dx * dx + dy * dy) ** 0.5
            if d < 1:
                px[x, y] = round((1 - d) ** 2 * GLOW_ALPHA * 255)
    mask = small.resize((W, H), Image.LANCZOS)
    img.paste(Image.new("RGB", (W, H), OLIVE), (0, 0), mask)
    return img


def background_cards(img: Image.Image) -> None:
    """Faint photo cards running off the left and right edges, so the full width
    is composed. They sit outside the safe area, so any crop may take them."""
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for x, y, w, h, angle in (
        (40, 300, 900, 560, 7),
        (-120, 980, 760, 470, -5),
        (3180, 240, 880, 550, -8),
        (3340, 960, 720, 450, 6),
    ):
        card = Image.new("RGBA", (w + 40, h + 40), (0, 0, 0, 0))
        ImageDraw.Draw(card).rounded_rectangle(
            [20, 20, w + 20, h + 20], radius=36, outline=OLIVE + (26,), width=7
        )
        card = card.rotate(angle, resample=Image.BICUBIC, expand=True)
        layer.alpha_composite(card, (x, y))
    img.paste(layer, (0, 0), layer)


def photo_card() -> Image.Image:
    """The picture itself: a drawn landscape in olive tints on a pale sky. It is
    the one thing the app leaves exactly as it found it, so it is drawn whole."""
    w, h = CARD_W * SS, CARD_H * SS
    card = Image.new("RGB", (w, h), WHITE)
    d = ImageDraw.Draw(card)

    horizon = 0.62
    for y in range(round(h * horizon) + 1):
        t = y / (h * horizon)
        d.line([(0, y), (w, y)], fill=mix(mix(WHITE, OLIVE, 0.28), mix(WHITE, OLIVE, 0.05), t))

    ridges = (
        (0.34, [(0, 0.60), (0.18, 0.44), (0.34, 0.56), (0.52, 0.38), (0.72, 0.55), (0.86, 0.47), (1, 0.58)]),
        (0.58, [(0, 0.74), (0.22, 0.62), (0.45, 0.73), (0.63, 0.60), (0.82, 0.71), (1, 0.66)]),
        (0.95, [(0, 0.88), (0.30, 0.80), (0.55, 0.87), (0.78, 0.79), (1, 0.85)]),
    )
    for tint, points in ridges:
        poly = [(x * w, y * h) for x, y in points] + [(w, h), (0, h)]
        d.polygon(poly, fill=mix(WHITE, OLIVE, tint))

    card = card.resize((CARD_W, CARD_H), Image.LANCZOS)

    rounded = Image.new("RGBA", (CARD_W, CARD_H), (0, 0, 0, 0))
    mask = Image.new("L", (CARD_W * SS, CARD_H * SS), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, CARD_W * SS - 1, CARD_H * SS - 1], radius=CARD_RADIUS * SS, fill=255
    )
    rounded.paste(card, (0, 0), mask.resize((CARD_W, CARD_H), Image.LANCZOS))
    return rounded


def paste_card(img: Image.Image, card: Image.Image, x: int, y: int) -> None:
    """Soft shadow first, so the card lifts off the ground the way the posters do."""
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x + 10, y + 26, x + CARD_W - 10, y + CARD_H + 20], radius=CARD_RADIUS, fill=TEXT + (48,)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(34))
    img.paste(shadow, (0, 0), shadow)
    img.paste(card, (x, y), card)


def gauge(img: Image.Image, x0: float, y0: float) -> None:
    """Cells the width of the picture above them: the solid ones are what the
    file takes now, the hollow ones what it no longer takes. Cells rather than a
    filled track, because a track with a marker on it reads as a scrubber."""
    cell = (CARD_W - BAR_GAP * (BAR_CELLS - 1)) / BAR_CELLS
    layer = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for i in range(BAR_CELLS):
        x = x0 + i * (cell + BAR_GAP)
        box = [x * SS, y0 * SS, (x + cell) * SS, (y0 + BAR_H) * SS]
        if i < round(BAR_CELLS * BAR_FILL):
            d.rounded_rectangle(box, radius=12 * SS, fill=OLIVE + (255,))
        else:
            d.rounded_rectangle(
                box, radius=12 * SS, outline=mix(GROUND, OLIVE, 0.38) + (255,), width=4 * SS
            )
    layer = layer.resize((W, H), Image.LANCZOS)
    img.paste(layer, (0, 0), layer)


def marker(img: Image.Image, cx: float, cy: float) -> None:
    """The one piece of lime, and the rule is that lime only ever sits behind
    black. An arrow down, for less, on the picture's own corner."""
    layer = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    half = BADGE / 2
    d.rounded_rectangle(
        [(cx - half) * SS, (cy - half) * SS, (cx + half) * SS, (cy + half) * SS],
        radius=30 * SS,
        fill=LIME + (255,),
    )
    shaft, head, stroke = 26, 16, 10
    d.line([(cx * SS, (cy - shaft) * SS), (cx * SS, (cy + shaft) * SS)], fill=TEXT + (255,), width=stroke * SS)
    d.line(
        [((cx - head) * SS, (cy + shaft - head) * SS), (cx * SS, (cy + shaft) * SS),
         ((cx + head) * SS, (cy + shaft - head) * SS)],
        fill=TEXT + (255,),
        width=stroke * SS,
        joint="curve",
    )
    layer = layer.resize((W, H), Image.LANCZOS)
    img.paste(layer, (0, 0), layer)


def render(guides: bool) -> Image.Image:
    img = ground()
    background_cards(img)

    cx = W / 2
    cy = (SAFE[1] + SAFE[3]) / 2
    total = CARD_H + GAP + BAR_H
    top = cy - total / 2
    card_x = round(cx - CARD_W / 2)

    paste_card(img, photo_card(), card_x, round(top))
    bar_y = top + CARD_H + GAP
    gauge(img, card_x, bar_y)
    marker(img, card_x + CARD_W - BADGE_INSET, top + CARD_H - BADGE_INSET)

    # The subject is the card and the gauge, and the marker sits on the card.
    # Checked rather than eyeballed, so a later tweak to the sizes above cannot
    # push something outside the safe area without saying so.
    subject = (card_x, top, card_x + CARD_W, bar_y + BAR_H)
    if not (SAFE[0] <= subject[0] and subject[2] <= SAFE[2]
            and SAFE[1] <= subject[1] and subject[3] <= SAFE[3]):
        raise SystemExit(f"the subject {tuple(round(v) for v in subject)} runs outside the safe area {SAFE}")

    if guides:
        d = ImageDraw.Draw(img)
        d.rectangle(SAFE, outline=(0, 200, 0), width=5)
    return img


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("--guides", action="store_true", help="draw the safe area, for review only")
    p.add_argument("--out", help="output path (default appstore/header/header[-guides].png)")
    a = p.parse_args()
    out = a.out or os.path.join("appstore", "header", f"header{'-guides' if a.guides else ''}.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    # No alpha channel: App Store Connect rejects a header that has one.
    render(a.guides).convert("RGB").save(out, optimize=True)
    print(out)


if __name__ == "__main__":
    main()
