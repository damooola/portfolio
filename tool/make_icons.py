"""Draws the DN monogram app icons and favicon into web/.

    python tool/make_icons.py
"""
from PIL import Image, ImageDraw

NIGHT = (17, 17, 17)
TEXT = (237, 237, 237)


# The DN mark on a 100 x 100 grid: same numbers as lib/widgets/dn_mark.dart
# and the loader SVG in web/index.html. Stroke 9, butt caps, square
# corners on the D, bevelled points on the N (miter limit 4).
STROKE = 9


def _mark_polygons(scale, ox, oy, k):
    """Filled shapes for the stroked mark, in pixels: unit u -> ox + u*k."""
    w = STROKE / 2

    def P(x, y):
        return (ox + x * k * scale, oy + y * k * scale)

    def rect(x0, y0, x1, y1):
        return [P(x0, y0), P(x1, y0), P(x1, y1), P(x0, y1)]

    shapes = []
    # D: stem and the two short bars, extended by half a stroke where they
    # meet so the corners come out square (a miter join at 90 degrees).
    shapes.append(rect(20 - w, 28 - w, 20 + w, 72 + w))
    shapes.append(rect(20 - w, 28 - w, 30, 28 + w))
    shapes.append(rect(20 - w, 72 - w, 30, 72 + w))
    # D bowl: a half-ellipse band, centre (30, 50), radii 20 x 22.
    import math
    outer, inner = [], []
    for i in range(0, 61):
        a = -math.pi / 2 + math.pi * i / 60
        outer.append(P(30 + (20 + w) * math.cos(a), 50 + (22 + w) * math.sin(a)))
        inner.append(P(30 + (20 - w) * math.cos(a), 50 + (22 - w) * math.sin(a)))
    shapes.append(outer + inner[::-1])

    # N: runs edge to edge of the D's band (23.5 to 76.5) with sharp
    # miter points, then everything outside the band is clipped off (in
    # monogram), so its tops and bottoms are flat and level with the D.
    def seg(a, b):
        (x0, y0), (x1, y1) = a, b
        dx, dy = x1 - x0, y1 - y0
        n = math.hypot(dx, dy)
        nx, ny = -dy / n * w, dx / n * w
        return [(x0 + nx, y0 + ny), (x1 + nx, y1 + ny),
                (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)]

    def meet(p1, p2, p3, p4):
        """Where line p1-p2 crosses line p3-p4."""
        (x1, y1), (x2, y2), (x3, y3), (x4, y4) = p1, p2, p3, p4
        den = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4)
        t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / den
        return (x1 + t * (x2 - x1), y1 + t * (y2 - y1))

    top, bot = 28 - w, 72 + w
    pts = [(61, bot), (61, top), (79, bot), (79, top)]
    segs = [seg(a, b) for a, b in zip(pts, pts[1:])]
    for q in segs:
        shapes.append([P(*v) for v in q])
    for s1, s2, j in [(segs[0], segs[1], pts[1]), (segs[1], segs[2], pts[2])]:
        # Miter: both outer edges extended to where they meet.
        for e1, e2 in [((s1[0], s1[1]), (s2[0], s2[1])), ((s1[3], s1[2]), (s2[3], s2[2]))]:
            m = meet(e1[0], e1[1], e2[0], e2[1])
            shapes.append([P(*j), P(*e1[1]), P(*m), P(*e2[0])])
    return shapes


def monogram(size, maskable=False, full_bleed=False):
    scale = 4  # draw big, downsample for smooth edges
    s = size * scale
    # Full bleed (apple-touch-icon): the white fills the square and iOS
    # rounds the corners itself.
    img = Image.new('RGBA', (s, s), TEXT if full_bleed else (NIGHT if maskable else (0, 0, 0, 0)))
    d = ImageDraw.Draw(img)
    # Maskable icons get cropped to a circle by some launchers: keep the
    # mark inside the central 80% safe zone.
    inset = int(s * (0.14 if maskable else 0.0))
    tile = s - 2 * inset
    radius = int(tile * 0.26)
    if not full_bleed:
        d.rounded_rectangle([inset, inset, s - inset - 1, s - inset - 1], radius=radius,
                            fill=TEXT)
    # Draw the mark on its own layer, keep only the cap-height band (which
    # flattens the N's points), then lay it on the tile.
    mark = Image.new('L', (s, s), 0)
    md = ImageDraw.Draw(mark)
    for poly in _mark_polygons(1, inset, inset, tile / 100):
        md.polygon(poly, fill=255)
    band = Image.new('L', (s, s), 0)
    k = tile / 100
    ImageDraw.Draw(band).rectangle(
        [0, inset + (28 - STROKE / 2) * k, s, inset + (72 + STROKE / 2) * k], fill=255)
    from PIL import ImageChops
    mark = ImageChops.multiply(mark, band)
    img.paste(Image.new('RGBA', (s, s), NIGHT + (255,)), (0, 0), mark)
    return img.resize((size, size), Image.LANCZOS)


monogram(32).save('web/favicon.png')
# Safari asks for these two at the site root whatever the page links to;
# without them it keeps showing a stale cached icon.
monogram(48).save('web/favicon.ico', sizes=[(16, 16), (32, 32), (48, 48)])
monogram(180, full_bleed=True).convert('RGB').save('web/apple-touch-icon.png')
monogram(192).save('web/icons/Icon-192.png')
monogram(512).save('web/icons/Icon-512.png')
monogram(192, maskable=True).save('web/icons/Icon-maskable-192.png')
monogram(512, maskable=True).save('web/icons/Icon-maskable-512.png')
print('wrote favicon and app icons')
