"""Render the four 99 Names packs. Run after sticker_art.py from the repo root.
Requires Pillow (WebP), uharfbuzz and freetype-py. Shape Arabic before scaling.
"""
import json
from math import pi, sin, cos
from pathlib import Path

import freetype
import uharfbuzz as hb
from PIL import Image, ImageDraw, ImageFont

out = Path("assets/stickers")
catalog = json.loads(Path("assets/names/catalog.json").read_text(encoding="utf8"))
manifest = out / "packs.json"
packs = [p for p in json.loads(manifest.read_text(encoding="utf8"))
         if not p["id"].startswith("mp_names_")]
face = "assets/NotoNaskh.ttf"
ft = freetype.Face(face)
ft.set_pixel_sizes(0, 320)
font = hb.Font(hb.Face(Path(face).read_bytes()))
font.scale = (320 * 64, 320 * 64)
white, gold = "#FFFDF1", "#FFDA8D"
palettes = [
    ("#0B433E", "#126052"), ("#123857", "#205278"),
    ("#48315C", "#674076"), ("#6B313D", "#914C50"),
]


def arabic(text):
    buf = hb.Buffer()
    buf.add_str(text)
    buf.guess_segment_properties()
    hb.shape(font, buf)
    layer = Image.new("L", (4500, 800))
    pen = 80
    for glyph, pos in zip(buf.glyph_infos, buf.glyph_positions):
        assert glyph.codepoint
        ft.load_glyph(glyph.codepoint, freetype.FT_LOAD_RENDER)
        slot = ft.glyph
        b = slot.bitmap
        if b.width:
            mask = Image.frombytes("L", (b.width, b.rows), bytes(b.buffer))
            x = round(pen + pos.x_offset / 64) + slot.bitmap_left
            y = 530 - round(pos.y_offset / 64) - slot.bitmap_top
            layer.paste(255, (x, y, x + b.width, y + b.rows), mask)
        pen += pos.x_advance / 64
    return layer.crop(layer.getbbox())


def star(draw, x, y, radius, color, n=4):
    draw.polygon([(x + cos(i*pi/n)*r, y + sin(i*pi/n)*r)
                  for i in range(2*n)
                  for r in [radius if i % 2 == 0 else radius * .48]], color)


def artwork(entry, palette):
    dark, light = palette
    canvas = Image.new("RGBA", (512, 512))
    draw = ImageDraw.Draw(canvas)
    for radius, color in [(223, white), (211, dark), (201, gold), (197, light)]:
        border = []
        for i in range(512):
            angle = i * pi / 256
            r = radius + 13 * cos(angle * 8)
            border.append((256 + r*cos(angle), 256 + r*sin(angle)))
        draw.polygon(border, color)
    draw.ellipse((69, 69, 443, 443), dark)
    for i in range(8):
        angle = i * pi / 4
        star(draw, 256+194*cos(angle), 256+194*sin(angle), 9, gold)
    for y, radius in [(104, 20), (398, 13)]:
        star(draw, 256, y, radius, gold, 8)
        for sign in (-1, 1):
            draw.line((256+sign*25, y, 256+sign*60, y), gold, 2)
            star(draw, 256+sign*69, y, 6, gold)
    words = entry["arabic"].split()
    lines = [entry["arabic"]] if len(words) < 3 else [" ".join(words[:2]), words[2]]
    masks = [arabic(line) for line in lines]
    scale = min(312 / max(m.width for m in masks),
                (174 - 8*(len(masks)-1)) / sum(m.height for m in masks))
    height = round(sum(m.height for m in masks)*scale) + 8*(len(masks)-1)
    y = 228 - height//2
    for mask in masks:
        mask = mask.resize((round(mask.width*scale), round(mask.height*scale)),
                           Image.Resampling.LANCZOS)
        x = 256 - mask.width//2
        canvas.paste(white, (x, y, x+mask.width, y+mask.height), mask)
        y += mask.height + 8
    label = entry["latin"]
    for size in range(39, 15, -1):
        latin = ImageFont.truetype(face, size)
        if latin.getlength(label) < 290:
            break
    draw.text((256, 353), label, font=latin, anchor="mm", fill=gold)
    return canvas


for i, palette in enumerate(palettes):
    first = i*25
    batch = catalog[first:first+25]
    key = f"mp_names_{i+1}"
    packs.append(dict(id=key, name=f"99 Names of Allah · {first+1}–{first+len(batch)}",
                      emoji="✨", labels=[n["arabic"] for n in batch], animated=False))
    for j, entry in enumerate(batch):
        image = artwork(entry, palette)
        path = out / f"{key}_{j}.webp"
        image.save(path, lossless=True)
        assert path.stat().st_size < 100*1024
        if not j:
            image.resize((96, 96), Image.Resampling.LANCZOS).save(out / f"{key}.png")
manifest.write_text(json.dumps(packs, ensure_ascii=False, indent=2)+"\n", encoding="utf8")
