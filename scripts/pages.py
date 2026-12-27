"""Builds sharp blue Mushaf pages: vector text placed inside the frame at 2x size."""
import glob, shutil, subprocess, sys
subprocess.run([sys.executable, "-m", "pip", "install", "-q", "--only-binary=:all:", "pymupdf==1.28.2"], check=True)
import pymupdf
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

def clone(url, to, folder):
    subprocess.run(f"rm -rf {to} && git clone -q --depth 1 --filter=blob:none --sparse {url} {to} && git -C {to} sparse-checkout set {folder}", shell=True, check=True)

clone("https://github.com/QuranHub/quran-pages-images", "/tmp/frames", "kfgqpc/hafs-wasat")
clone("https://github.com/Younes12345698/pro-muslim-mushaf", "/tmp/vectors", "svg")

def blue(im):
    mask = im.convert("HSV").getchannel("S").point(lambda s: min(255, max(0, s - 12) * 12))
    tint = ImageOps.colorize(im.convert("L"), black="#0B2545", mid="#2D80BC", white="#E7F6FD")
    out = Image.composite(tint, im, mask)
    out = Image.composite(Image.new("RGB", im.size, "#E7F6FD"), out, out.convert("L").point(lambda v: 255 if v > 240 else 0))
    # writing is pure black: dark pixels that are not strongly coloured
    sat = im.convert("HSV").getchannel("S").point(lambda s: 255 if s < 110 else 0)
    ink = ImageChops.multiply(dark(im), sat)
    area = Image.new("L", im.size, 0)   # only the writing area, so the frame stays light
    area.paste(255, (140, 138, 1476, 2270))
    ink = ImageChops.multiply(ink, area)
    black = im.convert("L").point(lambda v: int(255 * (v / 255) ** 2)).convert("RGB")
    return Image.composite(black, out, ink.filter(ImageFilter.MaxFilter(3)))

def dark(im):
    return im.convert("L").point(lambda v: 255 if v < 110 else 0)

X0, Y0, X1, Y1 = 140, 138, 1476, 2270   # inside the frame, at 2x

def build(n):
    src = Image.open(f"/tmp/frames/kfgqpc/hafs-wasat/{n}.jpg").convert("RGB")
    im = src.resize((1614, 2410), Image.LANCZOS)
    if n <= 2:  # the two decorated opening pages keep their own layout
        return blue(im.filter(ImageFilter.UnsharpMask(2, 120, 2)))
    box = im.crop((X0, Y0, X1, Y1))
    w, h = box.size
    sat = box.convert("HSV").getchannel("S").point(lambda s: 255 if s > 40 else 0)
    rows = sat.resize((1, h), Image.BOX).load()
    banner = [y for y in range(h) if rows[0, y] > 110]   # surah title bands
    keep = set(y + d for y in banner for d in range(-8, 9))
    for a, c in zip(banner, banner[1:]):   # fill the middle of each band
        if c - a < 150:
            keep.update(range(a, c))
    ink = dark(box)
    d = ImageDraw.Draw(ink)
    for y in keep:
        d.line((0, y, w, y), fill=0)
    l, t, r, b = ink.getbbox()
    if banner:
        t, b = min(t, banner[0]), max(b, banner[-1])
    page = pymupdf.open(f"/tmp/vectors/svg/{n:03}.svg")[0]
    z = 1500 / page.rect.width
    pix = page.get_pixmap(matrix=pymupdf.Matrix(z, z), alpha=False)
    text = Image.frombytes("RGB", (pix.width, pix.height), pix.samples)
    bx0, by0, bx1, by1 = dark(text).getbbox()
    # redraw the vector at exactly the final size, so nothing gets resampled
    sx, sy = z * (r - l) / (bx1 - bx0), z * (b - t) / (by1 - by0)
    pix = page.get_pixmap(matrix=pymupdf.Matrix(sx, sy), alpha=False, clip=pymupdf.Rect(bx0 / z, by0 / z, bx1 / z, by1 / z))
    text = Image.frombytes("RGB", (pix.width, pix.height), pix.samples).resize((r - l, b - t), Image.LANCZOS)
    text = text.convert("L").point(lambda v: int(255 * (v / 255) ** 1.6)).convert("RGB")
    layer = Image.new("RGB", box.size, "white")
    layer.paste(text, (l, t))
    for y in keep:
        if 0 <= y < h:
            layer.paste(box.crop((0, y, w, y + 1)), (0, y))
    im.paste(layer, (X0, Y0))
    return blue(im)

def finish(n):
    im = build(n)
    # surah names and the dark lines of the frame become black
    im = Image.composite(Image.new("RGB", im.size, "black"), im, im.convert("L").point(lambda v: 255 if v < 100 else 0))
    if n > 2:   # slimmer side borders leave more room for the page itself
        out = Image.new("RGB", (1614, 2410))
        for a, b, x, w in ((0, 124, 0, 86), (124, 1490, 86, 1442), (1490, 1614, 1528, 86)):
            out.paste(im.crop((a, 0, b, 2410)).resize((w, 2410), Image.LANCZOS), (x, 0))
        im = out
    return im.resize((1366, 2048), Image.LANCZOS)   # exact pixels of half an iPad Air 13

for n in range(1, 605):
    finish(n).save(f"QuranKareem/pages/{n}.jpg", quality=78)

# keep an icon that already exists elsewhere in the repo
for d in glob.glob("**/AppIcon.appiconset", recursive=True):
    if not d.startswith("QuranKareem/"):
        shutil.copytree(d, "QuranKareem/Assets.xcassets/AppIcon.appiconset", dirs_exist_ok=True)
        break
