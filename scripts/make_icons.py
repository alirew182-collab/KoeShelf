"""Рисует иконки KoeShelf: корешки на полке, высоты которых складываются в звуковую волну."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BG, SHELF = (20, 22, 27, 255), (237, 238, 242, 255)
BOOKS = [(0.30, (232, 160, 76)), (0.50, (237, 238, 242)), (0.36, (232, 160, 76)), (0.58, (237, 238, 242)), (0.42, (232, 160, 76))]
N = 1024


def draw(bg, scale=1.0, mono=False):
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if bg == "round":
        d.rounded_rectangle((0, 0, N - 1, N - 1), 220, fill=BG)
    elif bg == "full":
        d.rectangle((0, 0, N, N), fill=BG)
    s = N * scale
    x0, base = (N - s) / 2, (N - s) / 2 + s * 0.76
    w, gap = s * 0.088, s * 0.034
    x = x0 + (s - 5 * w - 4 * gap) / 2
    white = (255, 255, 255, 255)
    for h, c in BOOKS:
        d.rounded_rectangle((x, base - s * h, x + w, base), w * 0.28, fill=white if mono else c)
        x += w + gap
    d.rounded_rectangle((x0 + s * 0.17, base + s * 0.03, x0 + s * 0.83, base + s * 0.075), s * 0.02, fill=white if mono else SHELF)
    return im


def save(im, path, size):
    p = ROOT / path
    p.parent.mkdir(parents=True, exist_ok=True)
    im.resize((size, size), Image.LANCZOS).save(p)


res = "android/app/src/main/res/"
for name, k in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    save(draw("round"), f"{res}mipmap-{name}/ic_launcher.png", int(48 * k))
    save(draw(None, 0.62), f"{res}mipmap-{name}/ic_launcher_foreground.png", int(108 * k))
    save(draw(None, 1.15, True), f"{res}drawable-{name}/ic_notification.png", int(24 * k))
    save(draw(None), f"{res}drawable-{name}/splash.png", int(128 * k))
save(draw("round"), "assets/icons/app.png", 256)
draw("round").save(ROOT / "windows/runner/resources/app_icon.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
