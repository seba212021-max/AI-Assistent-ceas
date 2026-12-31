"""Desenează iconița: orbul, pe fundal negru-albastru."""
import math
from PIL import Image, ImageDraw, ImageFilter, ImageChops
N = 1024
def lumina(cx, cy, r, c, a):
    m = Image.radial_gradient("L").resize((int(2 * r), int(2 * r))); m = ImageChops.invert(m).point(lambda v: int(v * a))
    s = Image.new("RGB", (N, N)); s.paste(Image.new("RGB", m.size, c), (int(cx - r), int(cy - r)), m); return s
img = Image.new("RGB", (N, N), (6, 7, 20))
img = ImageChops.add(img, lumina(512, 512, 640, (80, 70, 230), .75))
R = 318; orb = Image.new("RGB", (N, N), (30, 26, 96))
for x, y, r, c, a in [(400, 380, 380, (92, 107, 255), 1), (660, 460, 340, (170, 88, 255), .95), (470, 690, 330, (60, 215, 255), .9), (640, 690, 260, (255, 120, 220), .55)]: orb = ImageChops.add(orb, lumina(x, y, r, c, a))
g = Image.new("L", (N, N)); ImageDraw.Draw(g).ellipse((320, 205, 704, 430), fill=95); orb = Image.composite(Image.new("RGB", (N, N), "white"), orb, g.filter(ImageFilter.GaussianBlur(38)))
m = Image.new("L", (N * 2, N * 2)); ImageDraw.Draw(m).ellipse([2 * v for v in (512 - R, 512 - R, 512 + R, 512 + R)], fill=255); img.paste(orb, mask=m.resize((N, N), Image.LANCZOS))
o = Image.new("L", (N * 2, N * 2)); d = ImageDraw.Draw(o)
for s in (-1, 1): d.rounded_rectangle([2 * v for v in (512 + s * 98 - 30, 432, 512 + s * 98 + 30, 584)], 60, fill=255)
o = o.resize((N, N), Image.LANCZOS); img = ImageChops.add(img, Image.merge("RGB", [o.filter(ImageFilter.GaussianBlur(22)).point(lambda v: v // 2)] * 3)); img.paste("white", mask=o)
for p in ("App/Watch", "App/iPhone"): img.save(f"{p}/Assets.xcassets/AppIcon.appiconset/icon.png")
