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
    tint = ImageOps.colorize(im.convert("L"), black="#0B2545", mid="#3F8FC0", white="#EDF7FC")
    out = Image.composite(tint, im, mask)
    return Image.composite(Image.new("RGB", im.size, "#EDF7FC"), out, out.convert("L").point(lambda v: 255 if v > 244 else 0))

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
    text = text.crop(dark(text).getbbox()).resize((r - l, b - t), Image.LANCZOS)
    layer = Image.new("RGB", box.size, "white")
    layer.paste(text, (l, t))
    for y in keep:
        if 0 <= y < h:
            layer.paste(box.crop((0, y, w, y + 1)), (0, y))
    im.paste(layer, (X0, Y0))
    return blue(im)

for n in range(1, 605):
    build(n).save(f"QuranKareem/pages/{n}.jpg", quality=72)

# keep an icon that already exists elsewhere in the repo
for d in glob.glob("**/AppIcon.appiconset", recursive=True):
    if not d.startswith("QuranKareem/"):
        shutil.copytree(d, "QuranKareem/Assets.xcassets/AppIcon.appiconset", dirs_exist_ok=True)
        break
