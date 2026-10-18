"""Header (3840x1646) and search result (1920x1280) assets for the App Store, same style as generate.py."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import generate as g  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

HERE = Path(__file__).parent
OUT = HERE / "fr-hero"
BOLD = "/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf"
REGULAR = "/usr/share/fonts/opentype/inter/InterDisplay-Regular.otf"
CORNER = g.PLATFORMS["ios"]["corner"]


def raw(name):
    return Image.open(HERE / "raw" / f"{name}.png")


def place(canvas, name, width, center_x, top):
    phone = g.framed_phone(raw(name), width, CORNER)
    g.with_shadow(canvas, phone, (round(center_x - phone.width / 2), round(top)))
    return phone


def icon_tile(size):
    icon = Image.open(HERE / "icon.png").convert("RGBA").resize((size, size), Image.LANCZOS)
    mask = Image.new("L", icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), round(size * 0.225), fill=255)
    tile = Image.new("RGBA", icon.size, (0, 0, 0, 0))
    tile.paste(icon, (0, 0), mask)
    return tile


def header():
    """Wide hero: a fan of five phones, no text (App Store overlays the app name and icon)."""
    w, h = 3840, 1646
    canvas = g.gradient((w, h), g.PINK, g.PINK_DEEP).convert("RGBA")
    phone_w = 620
    # phones rise from the bottom edge, the central one highest
    layout = [("trend", 0.16, 0.36), ("insights", 0.33, 0.22), ("tx", 0.50, 0.12), ("budget", 0.67, 0.22), ("budget_dark", 0.84, 0.36)]
    for name, x, y in sorted(layout, key=lambda item: -item[2]):
        place(canvas, name, phone_w, w * x, h * y)
    return canvas.convert("RGB")


def search_result():
    """3:2 card: icon, name and promise on the left, two phones on the right."""
    w, h = 1920, 1280
    canvas = g.gradient((w, h), g.PINK, g.PINK_DEEP).convert("RGBA")
    draw = ImageDraw.Draw(canvas)
    left = 130
    g.with_shadow(canvas, icon_tile(200), (left, 300))
    draw.text((left, 560), "Carbure", font=ImageFont.truetype(BOLD, 132), fill=g.WHITE)
    tagline = ImageFont.truetype(REGULAR, 58)
    for i, line in enumerate(["Reprenez le contrôle", "de votre budget familial"]):
        draw.text((left, 730 + i * 78), line, font=tagline, fill=(255, 255, 255, 225))
    place(canvas, "insights", 470, w * 0.62, 150)
    place(canvas, "budget", 520, w * 0.82, 90)
    return canvas.convert("RGB")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    header().save(OUT / "en-tete.png", optimize=True)
    search_result().save(OUT / "resultat-recherche.png", optimize=True)
    for f in sorted(OUT.iterdir()):
        print(f, Image.open(f).size, f.stat().st_size // 1024, "KB")
