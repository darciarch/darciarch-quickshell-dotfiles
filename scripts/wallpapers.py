#!/usr/bin/env python3
"""Lists the images in a folder as JSON: [{ path, name, thumb, colour, colours, palette }].

Thumbnails and colours are cached, so only new or changed images cost time.
colour is the main colour of a picture, colours every one that makes up a good part
of it, the main one first; the picker filters by those.
The palette has the colours that common/Theme.qml takes from the wallpaper; it is
null for the picture the built-in colours were picked from by hand."""
import colorsys
import hashlib
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

HAND_PICKED = "wallhaven-k82jl6.png"
SUFFIXES = {".png", ".jpg", ".jpeg", ".webp", ".bmp"}
VERSION = 2  # raise it after changing what is calculated
COLOURS = [(15, "red"), (45, "orange"), (70, "yellow"), (165, "green"),
           (250, "blue"), (290, "purple"), (340, "pink"), (361, "red")]  # up to these degrees

folder, cache = Path(sys.argv[1]).expanduser(), Path(sys.argv[2])


def colour_hex(hue, lightness, saturation):
    return "#%02x%02x%02x" % tuple(round(255 * c) for c in colorsys.hls_to_rgb(hue % 1, lightness, saturation))


def distance(a, b):
    return np.abs((a - b + 0.5) % 1 - 0.5)


def strongest_hue(hues, weights):
    """Centre of the fullest 30 degree stretch of the colour wheel"""
    counts, _ = np.histogram(hues, bins=36, range=(0, 1), weights=weights)
    smooth = counts + np.roll(counts, 1) + np.roll(counts, -1)
    return (int(smooth.argmax()) + 0.5) / 36


def colour_name(degrees):
    return next(n for limit, n in COLOURS if degrees < limit)


def colour_names(main, hue, saturation, value, vivid):
    """Every colour with a good share of what there is to see, main first, then by share"""
    names = np.select([hue * 360 < limit for limit, _ in COLOURS], [n for _, n in COLOURS], default="red")
    seen = vivid > 0.2
    total = vivid.sum() or 1
    shares = {}
    for name in dict.fromkeys(n for _, n in COLOURS):
        part = names == name
        share = vivid[part].sum() / total
        if share >= 0.1 and (seen & part).mean() >= 0.03:  # and not only a faint cast
            shares[name] = share
    if ((saturation < 0.15) & (value > 0.3)).mean() > 0.35:  # much plain white or gray
        shares["gray"] = 0
    return [main] + sorted((n for n in shares if n != main), key=shares.get, reverse=True)


def analyse(image):
    pixels = np.asarray(image.convert("HSV").resize((96, 54)), float).reshape(-1, 3) / 255
    hue, saturation, value = pixels.T
    vivid = saturation * value  # how much colour there is to see

    # Name of the main colour, for the filter in the picker
    if vivid.mean() < 0.12:
        name = "gray"
    else:
        name = colour_name(strongest_hue(hue, vivid ** 2) * 360)

    # Surfaces and text share the hue of the shadows, accents are the two strongest colours
    tone = saturation.mean()
    base = strongest_hue(hue, saturation * (1 - value) + 0.02 * vivid)
    accent = strongest_hue(hue, vivid ** 3)
    far = distance(hue, accent) > 1 / 6
    second = strongest_hue(hue[far], vivid[far] ** 3) if (vivid[far] > 0.25).sum() > 0.01 * hue.size else accent + 0.42
    soft = min(1, tone * 1.6)  # gray pictures get gray surfaces
    rich = 0.35 + 0.65 * min(1, vivid.max() * 1.2) if name != "gray" else 0.3

    palette = {
        "ink": colour_hex(base, 0.075, 0.7 * soft),
        "tint": colour_hex(base, 0.83, 0.95 * soft),
        "text": colour_hex(base, 0.965, 0.9 * soft),
        "dim": colour_hex(base, 0.76, 0.42 * soft),
        "faint": colour_hex(base, 0.57, 0.32 * soft),
        "coral": colour_hex(accent, 0.67, rich),
        "peak": colour_hex(accent, 0.84, rich),
        "water": colour_hex(second, 0.66, rich),
        "violet": colour_hex(base, 0.45, 0.54 * soft),
        "violetDark": colour_hex(base, 0.33, 0.6 * soft),
    }
    return colour_names(name, hue, saturation, value, vivid), palette


def entry(path):
    stat = path.stat()
    key = hashlib.sha1(f"{VERSION}:{path}:{stat.st_mtime_ns}:{stat.st_size}".encode()).hexdigest()
    thumb, meta = cache / f"{key}.jpg", cache / f"{key}.json"
    if not (thumb.exists() and meta.exists()):
        try:
            with Image.open(path) as source:
                source.draft("RGB", (1200, 1200))
                image = ImageOps.fit(source.convert("RGB"), (1120, 700))
        except OSError:
            return None
        image.save(thumb, quality=88)
        meta.write_text(json.dumps(analyse(image)))
    colours, palette = json.loads(meta.read_text())
    return {"path": str(path), "name": path.stem, "thumb": str(thumb), "colour": colours[0], "colours": colours,
            "palette": None if path.name == HAND_PICKED else palette}


if __name__ == "__main__":
    cache.mkdir(parents=True, exist_ok=True)
    images = sorted((p for p in folder.iterdir() if p.suffix.lower() in SUFFIXES), key=lambda p: p.name.lower()) if folder.is_dir() else []
    with ProcessPoolExecutor(min(8, max(1, len(images)))) as pool:
        entries = [e for e in pool.map(entry, images) if e]
    print(json.dumps(entries))

    # Thumbnails of pictures that are gone, or from an older VERSION
    if folder.is_dir():
        kept = {Path(e["thumb"]).stem for e in entries}
        for old in cache.iterdir():
            if old.suffix in {".jpg", ".json"} and old.stem not in kept:
                old.unlink(missing_ok=True)
