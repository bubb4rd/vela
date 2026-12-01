# Draws the Vela app icon (Frame 55): the swept-sail mark with its amber-to-vermilion
# gradient on a dark charcoal rounded square (#1A1A1A). The file names are the ones
# the build and packaging already use:
#   assets/veyra.ico            compiled into the exe (CMakeLists.txt, version.rc.in)
#   assets/veyra-app-icon.png   packaged beside it (package-qml-release.py)
# usage: python tools/qt_probe/make-vela-icon.py   (needs Pillow)
from pathlib import Path

from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parents[2] / 'assets'
SIZES = (16, 20, 24, 32, 40, 48, 64, 96, 128, 256)
BG = (26, 26, 26)
STOPS = (
    (0.00, (0xF1, 0x9E, 0x18)),
    (0.35, (0xEE, 0x7A, 0x17)),
    (0.55, (0xEA, 0x57, 0x15)),
    (0.75, (0xE7, 0x34, 0x14)),
    (1.00, (0xE6, 0x24, 0x14)),
)
ASPECT = 1.9215
OVERSAMPLE = 8


def sample_gradient(t):
    t = min(1.0, max(0.0, t))
    for i in range(len(STOPS) - 1):
        t0, c0 = STOPS[i]
        t1, c1 = STOPS[i + 1]
        if t <= t1:
            u = (t - t0) / (t1 - t0) if t1 > t0 else 0.0
            return tuple(round(a + (b - a) * u) for a, b in zip(c0, c1))
    return STOPS[-1][1]


def sail_polygon(ox, oy, w, h, steps=200):
    """Exact Frame 55 sail polygon: flat top, 45-deg right edge, cubic Bezier inner arc."""
    p0 = (0.4796 * w, h)
    p1 = (0.8029 * w, 0.3663 * h)
    p2 = (0.5609 * w, 0.0341 * h)
    p3 = (0.0, 0.0)
    pts = [(ox, oy), (ox + w, oy), (ox + p0[0], oy + p0[1])]
    for i in range(1, steps + 1):
        t = i / steps
        mt = 1.0 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        pts.append((ox + x, oy + y))
    return pts


def icon(size):
    n = size * OVERSAMPLE
    # Frame 55 layout: generous dark headroom above, sail anchored cleanly in the lower half.
    # At tiny taskbar sizes (<=32px), nudge slightly larger and higher so the mark reads clearly.
    if size <= 32:
        w = n * 0.88
        ox = n * 0.06
        oy = n * 0.36
    else:
        w = n * 0.8685
        ox = n * 0.075
        oy = n * 0.4905
    h = w / ASPECT

    mask = Image.new('L', (n, n), 0)
    ImageDraw.Draw(mask).polygon(sail_polygon(ox, oy, w, h), fill=255)

    ramp = Image.new('RGB', (n, 1))
    for x in range(n):
        t = (x - ox) / w
        ramp.putpixel((x, 0), sample_gradient(t))

    image = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(image).rounded_rectangle(
        (0, 0, n - 1, n - 1), radius=n * 0.22, fill=BG + (255,)
    )
    image.paste(ramp.resize((n, n)), (0, 0), mask)
    return image.resize((size, size), Image.LANCZOS)


if __name__ == '__main__':
    frames = [icon(s) for s in SIZES]
    frames[-1].save(
        ASSETS / 'veyra.ico',
        sizes=[(s, s) for s in SIZES],
        append_images=frames[:-1],
    )
    icon(1024).save(ASSETS / 'veyra-app-icon.png', optimize=True)
    print('wrote veyra.ico and veyra-app-icon.png (Frame 55)')
