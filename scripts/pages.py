"""Downloads the 604 Madina Mushaf pages and recolours the frame to blue."""
import glob, shutil, subprocess
from PIL import Image, ImageOps

subprocess.run("git clone --depth 1 --filter=blob:none --sparse https://github.com/QuranHub/quran-pages-images /tmp/q && git -C /tmp/q sparse-checkout set kfgqpc/hafs-wasat", shell=True, check=True)

def blue(src):
    im = Image.open(src).convert("RGB")
    # coloured pixels (frame, ornaments) become blue; black text and white paper stay
    mask = im.convert("HSV").getchannel("S").point(lambda s: min(255, max(0, s - 12) * 12))
    tint = ImageOps.colorize(im.convert("L"), black="#0B2545", mid="#3F8FC0", white="#EDF7FC")
    out = Image.composite(tint, im, mask)
    # white paper gets the same pale blue as the app background
    return Image.composite(Image.new("RGB", im.size, "#EDF7FC"), out, out.convert("L").point(lambda v: 255 if v > 244 else 0))

for n in range(1, 605):
    blue(f"/tmp/q/kfgqpc/hafs-wasat/{n}.jpg").save(f"QuranKareem/pages/{n}.jpg", quality=82)

# keep an icon that already exists elsewhere in the repo
for d in glob.glob("**/AppIcon.appiconset", recursive=True):
    if not d.startswith("QuranKareem/"):
        shutil.copytree(d, "QuranKareem/Assets.xcassets/AppIcon.appiconset", dirs_exist_ok=True)
        break
