"""Draws the cute pieces for the Freedom Wall (art/wall/), the season calendar (art/calendar/) and
the desk upgrades (art/upgrades/).

Same 3x pixel art as window_art.py, built on its Canvas. Small sprites and stickers are written as
text grids below (one letter per art pixel, see COLORS), then cut out like die-cut stickers: a
white ring round the shape, then a dark outline. 9-slice margins are listed where each piece is
used (scenes/day/freedom_wall.gd and calendar.gd), so update both together.

No dependencies beyond the standard library. Run from the repo root:
    python tools/art/cute_art.py
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from window_art import CLEAR, CREAM, INK, Canvas, drop_shadow, hex_color  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art")
WALL = os.path.join(ROOT, "wall")
CALENDAR = os.path.join(ROOT, "calendar")
UPGRADES = os.path.join(ROOT, "upgrades")

WHITE = (255, 255, 255, 255)

# Letters used in the text grids. "." is see-through.
COLORS = {
    ".": CLEAR,
    "k": INK,
    "w": WHITE,
    "c": CREAM,
    "y": hex_color("ffd75e"),
    "Y": hex_color("e0a82e"),
    "o": hex_color("f5a25a"),
    "O": hex_color("d07a35"),
    "r": hex_color("e8574a"),
    "R": hex_color("b8382a"),
    "p": hex_color("ff9fb8"),
    "P": hex_color("e86a8e"),
    "b": hex_color("8fc0f0"),
    "B": hex_color("3b6ea5"),
    "D": hex_color("2a4d78"),
    "g": hex_color("7fd39a"),
    "G": hex_color("2f7d46"),
    "l": hex_color("c9adf2"),
    "L": hex_color("8a6cc8"),
    "s": hex_color("dfe4e6"),
    "S": hex_color("98a2a8"),
    "n": hex_color("c98f55"),
    "N": hex_color("7a5230"),
    "q": hex_color("9fd0e8"),
    "d": hex_color("4a5560"),
}


def from_grid(rows):
    width = len(rows[0])
    canvas = Canvas(width, len(rows))
    for y, row in enumerate(rows):
        assert len(row) == width, "row %d is %d wide, not %d: %r" % (y, len(row), width, row)
        for x, letter in enumerate(row):
            canvas.set(x, y, COLORS[letter])
    return canvas


def sticker(rows, shadow=False):
    """A die-cut sticker: the art, a white ring round it, then a dark outline (and a hard shadow)."""
    art = from_grid(rows)
    pad = 3 if shadow else 2
    canvas = Canvas(art.width + pad * 2, art.height + pad * 2)
    solid = set()
    for y in range(art.height):
        for x in range(art.width):
            if art.pixels[y][x][3] > 0:
                solid.add((x + 2, y + 2))

    def grow(cells):
        out = set(cells)
        for x, y in cells:
            for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
                out.add((x + dx, y + dy))
        return out

    ring = grow(solid)
    edge = grow(ring)
    if shadow:
        for x, y in edge:
            canvas.set(x + 1, y + 1, INK)
    for x, y in edge:
        canvas.set(x, y, INK)
    for x, y in ring:
        canvas.set(x, y, WHITE)
    for y in range(art.height):
        for x in range(art.width):
            if art.pixels[y][x][3] > 0:
                canvas.set(x + 2, y + 2, art.pixels[y][x])
    return canvas


def shade(color, amount):
    """Mixes a color toward black (amount > 0) or white (amount < 0)."""
    target = 0 if amount > 0 else 255
    amount = abs(amount)
    return tuple(round(c + (target - c) * amount) for c in color[:3]) + (color[3],)


# --- Freedom Wall -------------------------------------------------------------------------------

CORK = hex_color("c99b66")
CORK_DARK = hex_color("ad7f4d")
CORK_DEEP = hex_color("94683a")
CORK_LIGHT = hex_color("dcb27c")


def cork_tile():
    """Cork that tiles both ways: a warm base with dark and light crumbs that wrap round."""
    size = 32
    canvas = Canvas(size, size, CORK)
    rng = random.Random(7)
    for _ in range(150):
        x, y = rng.randrange(size), rng.randrange(size)
        roll = rng.random()
        color = CORK_LIGHT if roll < 0.3 else CORK_DEEP if roll > 0.88 else CORK_DARK
        canvas.set(x, y, color)
        if rng.random() < 0.3:
            canvas.set((x + 1) % size, y, color)
    canvas.save("cork_tile.png", out=WALL)


FRAME_LIGHT = hex_color("e2b27a")
FRAME_MID = hex_color("c98f55")
FRAME_DARK = hex_color("9c6838")
FRAME_INNER = hex_color("5a3a1e")


def frame():
    """The board's wooden frame as a 9-slice, 5 art pixels thick, light from the top left, a nail
    in each corner. The middle is see-through: the cork shows through it."""
    size = 16
    last = size - 1
    border = 5
    canvas = Canvas(size, size)
    for y in range(size):
        for x in range(size):
            if x < border or y < border or x > last - border or y > last - border:
                canvas.set(x, y, FRAME_MID)
    canvas.rect(1, 1, last - 1, 1, FRAME_LIGHT)
    canvas.rect(1, 1, 1, last - 1, FRAME_LIGHT)
    canvas.rect(1, last - 1, last - 1, last - 1, FRAME_DARK)
    canvas.rect(last - 1, 1, last - 1, last - 1, FRAME_DARK)
    # The lip the cork sits under, darker on the top and left where the frame shades it.
    inner = border - 1
    canvas.rect(inner, inner, last - inner, inner, FRAME_INNER)
    canvas.rect(inner, inner, inner, last - inner, FRAME_INNER)
    canvas.rect(inner, last - inner, last - inner, last - inner, FRAME_DARK)
    canvas.rect(last - inner, inner, last - inner, last - inner, FRAME_DARK)
    canvas.outline(0, 0, last, last, INK)
    for cx, cy in [(2, 2), (last - 3, 2), (2, last - 3), (last - 3, last - 3)]:
        canvas.set(cx, cy, COLORS["s"])
        canvas.set(cx + 1, cy, COLORS["S"])
        canvas.set(cx, cy + 1, COLORS["S"])
        canvas.set(cx + 1, cy + 1, FRAME_INNER)
    canvas.save("frame.png", out=WALL)


PINS = {
    "red": hex_color("e8574a"),
    "blue": hex_color("5b8fd0"),
    "yellow": hex_color("ffc94a"),
    "green": hex_color("4fb06e"),
    "pink": hex_color("ff8fb1"),
}


def pin(name, color):
    """A round pushpin seen from above, with a soft shadow on the cork below and to the right."""
    size = 12
    canvas = Canvas(size, size)
    center = 4.5
    shadow = (INK[0], INK[1], INK[2], 110)

    def inside(x, y, cx, cy, radius):
        return math.hypot(x - cx, y - cy) <= radius

    for y in range(size):
        for x in range(size):
            if inside(x, y, center + 1.5, center + 1.5, 4.6):
                canvas.set(x, y, shadow)
    for y in range(size):
        for x in range(size):
            if inside(x, y, center, center, 4.6):
                canvas.set(x, y, INK)
            if inside(x, y, center, center, 3.6):
                canvas.set(x, y, color)
            if inside(x, y, center + 0.8, center + 0.8, 3.6) and not inside(x, y, center - 0.4, center - 0.4, 3.0):
                if inside(x, y, center, center, 3.6):
                    canvas.set(x, y, shade(color, 0.25))
    canvas.rect(3, 2, 4, 2, WHITE)
    canvas.set(2, 3, WHITE)
    canvas.set(3, 3, shade(color, -0.55))
    canvas.save("pin_%s.png" % name, out=WALL)


TAPES = {
    "pink": (hex_color("ffb3c8", 215), hex_color("ffffff", 215)),
    "mint": (hex_color("a8e3c0", 215), hex_color("e9fff2", 215)),
    "yellow": (hex_color("ffe08a", 215), hex_color("fff8dc", 215)),
}


def tape(name, base, accent):
    """A strip of washi tape: see-through, patterned, with torn zigzag ends."""
    width, height = 22, 7
    canvas = Canvas(width, height)
    for y in range(height):
        for x in range(width):
            # Torn ends: every other row reaches one pixel further.
            if (x == 0 or x == width - 1) and y % 2 == 1:
                continue
            color = base
            if name == "pink" and (x + (y // 3) * 2) % 4 == 1 and y % 3 == 1:
                color = accent
            elif name == "mint" and (x + y) % 5 == 0:
                color = accent
            elif name == "yellow" and y in (2, 4):
                color = accent
            canvas.set(x, y, color)
    canvas.save("tape_%s.png" % name, out=WALL)


def note():
    """A sticky note as a 9-slice, drawn white so UiKit can tint it pastel: a gummed strip across
    the top, a curled bottom-right corner and a hard shadow. Body 15x15, then the shadow."""
    size = 16
    last = size - 2
    canvas = Canvas(size, size)
    canvas.rect(0, 0, last, last, WHITE)
    canvas.rect(1, 1, last - 1, 2, (236, 236, 236, 255))
    canvas.rect(1, last - 1, last - 1, last - 1, (240, 240, 240, 255))
    canvas.outline(0, 0, last, last, INK)
    drop_shadow(canvas, last, last)
    # The curl: the corner lifts off the board and folds up, showing its back.
    fold = 4
    top = last - fold
    for y in range(top, last + 2):
        for x in range(top, last + 2):
            d = (x - top) + (y - top)
            if d > fold:
                canvas.set(x, y, CLEAR)
            elif d == fold:
                canvas.set(x, y, INK)
            elif x == top and y >= top or y == top and x >= top:
                pass
            elif d >= fold - 1:
                canvas.set(x, y, INK)
    # The folded-up flap, a shade darker than the note.
    for y in range(top + 1, last + 1):
        for x in range(top + 1, last + 1):
            d = (x - top) + (y - top)
            if d < fold:
                canvas.set(x, y, (214, 214, 214, 255))
    canvas.rect(top, top, top, top + fold - 1, INK)
    canvas.rect(top, top, top + fold - 1, top, INK)
    for step in range(fold):
        canvas.set(top + fold - step, top + step, INK)
    # The shadow under the lifted corner.
    canvas.set(last + 1, top + 1, INK)
    canvas.set(top + 1, last + 1, INK)
    canvas.save("note.png", out=WALL)


def bunting():
    """A string of little flags, tiled along the top of the board."""
    flag = [
        "kkkkkkkkkk",
        "kwffffffFk",
        ".kffffffk.",
        ".kfffffFk.",
        "..kffffk..",
        "..kfffFk..",
        "...kffk...",
        "...kfFk...",
        "....kk....",
    ]
    width, height = 48, 12
    canvas = Canvas(width, height)
    canvas.rect(0, 1, width - 1, 1, hex_color("f4ecd8"))
    canvas.rect(0, 2, width - 1, 2, INK)
    for i, letter in enumerate("pygb"):
        fill = COLORS[letter]
        left = i * 12 + 1
        for row, line in enumerate(flag):
            for col, mark in enumerate(line):
                color = {"k": INK, "w": shade(fill, -0.5), "f": fill, "F": shade(fill, 0.15)}.get(mark)
                if color is not None:
                    canvas.set(left + col, 2 + row, color)
    canvas.save("bunting.png", out=WALL)


def band_tile():
    """The green band's wallpaper: USC green with soft dots in a staggered grid."""
    size = 12
    canvas = Canvas(size, size, hex_color("1f5a3d"))
    dot = hex_color("2a6a4a")
    for cx, cy in [(2, 2), (8, 8)]:
        canvas.rect(cx, cy, cx + 1, cy + 1, dot)
    canvas.save("band_tile.png", out=WALL)


def scallop():
    """A gold scalloped trim hanging under the green band, like a shop awning."""
    rows = [
        "yyyyyyyy",
        "yyyyyyyy",
        "kyyyyyyk",
        ".kYYYYk.",
        "..kkkk..",
    ]
    from_grid(rows).save("scallop.png", out=WALL)


# A shy little ghost on the sky blue the regulars' portraits use, for anonymous posts.
GHOST = [
    "kkkkkkkkkkkk",
    "kqqqqqqqqqqk",
    "kqqqwwwwqqqk",
    "kqqwwwwwwqqk",
    "kqqwkwwkwqqk",
    "kqqwkwwkwqqk",
    "kqqpwwwwpqqk",
    "kqqwwwwwwqqk",
    "kqqwwwwwwqqk",
    "kqqwqwwqwqqk",
    "kqqqqqqqqqqk",
    "kkkkkkkkkkkk",
]

WALL_STICKERS = {
    "heart": [
        "............",
        ".pppp..pppp.",
        "ppwwpppppppp",
        "ppwppppppppp",
        "pppppppppppp",
        "pppppppppppP",
        ".pppppppppP.",
        "..ppppppPP..",
        "...ppppPP...",
        "....ppPP....",
        ".....PP.....",
        "............",
    ],
    "star": [
        ".....yy.....",
        "....yyyy....",
        "....ywyy....",
        "yyyyywyyyyyy",
        ".yyykyykyyY.",
        "..ypyyyypY..",
        "...yyyyyY...",
        "...yyyyyY...",
        "..yyyY.yyY..",
        "..yyY...yY..",
        ".yY......yY.",
        "............",
    ],
    "flower": [
        "....llll....",
        "...llllll...",
        ".ll.llll.ll.",
        "llll.ll.llll",
        "llllyyyyllll",
        ".lllyyyylll.",
        ".lllyyyylll.",
        "llllyyyyllll",
        "llll.ll.llll",
        ".ll.llll.ll.",
        "...llllll...",
        "....llll....",
    ],
    "smiley": [
        "...yyyyyy...",
        "..yyyyyyyy..",
        ".yyyyyyyyyy.",
        "yyykyyyykyyy",
        "yyykyyyykyyy",
        "yyyyyyyyyyyy",
        "ypyyyyyyyypy",
        "yyykyyyykyyy",
        "yyyykkkkyyyy",
        ".yyyyyyyyyy.",
        "..yyyyyyyy..",
        "...yyyyyy...",
    ],
    "cat": [
        ".o........o.",
        ".oo......oo.",
        ".opo....opo.",
        ".oooooooooo.",
        "oooooooooooo",
        "oookooookooo",
        "oookooookooo",
        "opoooooooopo",
        "oooooppooooo",
        ".ooookkoooo.",
        "..oooooooo..",
        "............",
    ],
}


# --- Calendar -----------------------------------------------------------------------------------

def page_tile():
    """Warm grid paper for the calendar page, so the white day cards stand out on it."""
    size = 8
    canvas = Canvas(size, size, hex_color("f3e6c8"))
    canvas.rect(0, 0, size - 1, 0, hex_color("e8d6ad"))
    canvas.rect(0, 0, 0, size - 1, hex_color("e8d6ad"))
    canvas.save("page_tile.png", out=CALENDAR)


def wall_tile():
    """The office wall behind the calendar: mint with soft stripes."""
    width, height = 16, 4
    canvas = Canvas(width, height, hex_color("dfe7e4"))
    canvas.rect(0, 0, 3, height - 1, hex_color("d5e0dc"))
    canvas.save("wall_tile.png", out=CALENDAR)


def cell():
    """A day card as a 9-slice: rounded corners, a dark outline and a hard shadow, drawn white so
    the calendar can tint it per day. Body 9x9, then the shadow."""
    size = 10
    last = size - 2
    canvas = Canvas(size, size)
    canvas.rect(0, 0, last, last, WHITE)
    canvas.outline(0, 0, last, last, INK)
    drop_shadow(canvas, last, last)
    # Round the corners off by one pixel, shadow included.
    for x, y in [(0, 0), (last, 0), (0, last)]:
        canvas.set(x, y, CLEAR)
    canvas.set(last, last, INK)
    canvas.set(last + 1, last + 1, CLEAR)
    canvas.set(last + 1, 1, CLEAR)
    canvas.set(1, last + 1, CLEAR)
    canvas.set(last + 1, 2, INK)
    canvas.set(2, last + 1, INK)
    canvas.save("cell.png", out=CALENDAR)


def ring():
    """A binder ring going into a punched hole at the top of the calendar."""
    rows = [
        ".kkkk.",
        "kwsssk",
        "kwssSk",
        "kwssSk",
        "kwssSk",
        "kwssSk",
        "kwssSk",
        "kwssSk",
        "kwssSk",
        "kkkkkk",
        "kkkkkk",
        ".kkkk.",
    ]
    from_grid(rows).save("ring.png", out=CALENDAR)


def sparkle():
    """A little four-point twinkle for today's square."""
    rows = [
        "...k...",
        "..kyk..",
        ".kyyyk.",
        "kyywyyk",
        ".kyyyk.",
        "..kyk..",
        "...k...",
    ]
    from_grid(rows).save("sparkle.png", out=CALENDAR)


# --- Desk upgrades ------------------------------------------------------------------------------

def outlined(art):
    """A dark outline round the art and a soft shadow under it, for things that sit on the desk."""
    canvas = Canvas(art.width + 2, art.height + 3)
    solid = {(x, y) for y in range(art.height) for x in range(art.width) if art.pixels[y][x][3] > 0}
    shadow = (INK[0], INK[1], INK[2], 70)
    bottom = max(y for _, y in solid)
    feet = [x for x, y in solid if y == bottom]
    for x in range(min(feet) - 1, max(feet) + 4):
        canvas.set(x + 1, bottom + 3, shadow)
    for x, y in solid:
        for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
            canvas.set(x + 1 + dx, y + 1 + dy, INK)
    for x, y in solid:
        canvas.set(x + 1, y + 1, art.pixels[y][x])
    return canvas


def desk_fan():
    """A little pastel desk fan: a round cage with three blades, on a stand."""
    art = Canvas(20, 22)
    cx, cy = 9.5, 8.5
    blade, blade_dark = COLORS["b"], COLORS["B"]
    for y in range(18):
        for x in range(20):
            d = math.hypot(x - cx, y - cy)
            if d <= 8.6:
                art.set(x, y, hex_color("e9f4fb"))
                angle = math.atan2(y - cy, x - cx)
                petal = math.cos(3 * angle)
                if d <= 6.8 and petal > 0.25:
                    art.set(x, y, blade if petal < 0.8 else blade_dark)
                if 7.4 < d <= 8.6:
                    art.set(x, y, COLORS["S"])
                elif d > 2.0 and d <= 7.4 and (round(math.degrees(angle)) % 45 == 0):
                    art.set(x, y, COLORS["s"])
                if d <= 1.8:
                    art.set(x, y, WHITE)
    art.rect(9, 17, 10, 19, COLORS["b"])
    art.rect(5, 20, 14, 21, COLORS["B"])
    art.rect(6, 20, 13, 20, COLORS["b"])
    outlined(art).save("desk_fan.png", scale=4, out=UPGRADES)


def folding_chair():
    """A red folding chair: back rest, seat and crossed legs."""
    rows = [
        "....rrrrrrrrrrrr....",
        "....rwwrrrrrrrrr....",
        "....rrrrrrrrrrrr....",
        "....RRRRRRRRRRRR....",
        "....S..........S....",
        "....S..........S....",
        "....S..........S....",
        "...rrrrrrrrrrrrrr...",
        "...rwwrrrrrrrrrrr...",
        "...RRRRRRRRRRRRRR...",
        "....S..........S....",
        ".....S........S.....",
        "......S......S......",
        ".......S....S.......",
        "........SssS........",
        "........SssS........",
        ".......S....S.......",
        "......S......S......",
        ".....S........S.....",
        "....S..........S....",
        "...SS..........SS...",
    ]
    outlined(from_grid(rows)).save("folding_chair.png", scale=4, out=UPGRADES)


def barcode_scanner():
    """A handheld barcode scanner with its red window and a little trigger."""
    rows = [
        "....................",
        "..dddddddddddddd....",
        ".dsswsssssssssddd...",
        "rdsssssssssssssdd...",
        "rdsssssssssssssdd...",
        "rdddddddddddddddd...",
        ".........yddssssd...",
        ".........ydssssdd...",
        "..........dssssd....",
        ".........ddssssd....",
        ".........dssssdd....",
        ".........dssssd.....",
        "........ddssssd.....",
        "........dssssdd.....",
        "........dddddd......",
    ]
    outlined(from_grid(rows)).save("barcode_scanner.png", scale=4, out=UPGRADES)


if __name__ == "__main__":
    cork_tile()
    frame()
    for pin_name, pin_color in PINS.items():
        pin(pin_name, pin_color)
    for tape_name, (tape_base, tape_accent) in TAPES.items():
        tape(tape_name, tape_base, tape_accent)
    note()
    bunting()
    band_tile()
    scallop()
    from_grid(GHOST).save("anonymous.png", out=WALL)
    for sticker_name, sticker_rows in WALL_STICKERS.items():
        sticker(sticker_rows, shadow=True).save("sticker_%s.png" % sticker_name, out=WALL)
    page_tile()
    wall_tile()
    cell()
    ring()
    sparkle()
    desk_fan()
    folding_chair()
    barcode_scanner()
