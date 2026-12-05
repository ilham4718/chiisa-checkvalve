# encoding: UTF-8
# Ikon toolbar Chiisa Check Valve (tampak samping swing check valve).
import os
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'chiisa_checkvalve', 'icons')
os.makedirs(OUT, exist_ok=True)


def draw(size):
    ss = 8
    W = size * ss
    im = Image.new('RGBA', (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    u = W / 32.0

    def E(cx, cy, rx, ry, fill=None, outline=None, width=1):
        box = [cx * u - rx * u, cy * u - ry * u, cx * u + rx * u, cy * u + ry * u]
        d.ellipse(box, fill=fill, outline=outline, width=int(width * u))

    def R(x0, y0, x1, y1, fill=None, outline=None, width=1):
        d.rectangle([x0 * u, y0 * u, x1 * u, y1 * u], fill=fill,
                    outline=outline, width=int(width * u))

    body = (0x8A, 0x8F, 0x94, 255)
    dark = (0x3A, 0x3F, 0x44, 255)
    steel = (0xC9, 0xCE, 0xD4, 255)

    # bodi globe
    E(16, 19.5, 9.2, 9.2, fill=body)
    # flange kiri/kanan (tampak samping)
    R(4.6, 12.0, 7.2, 27.0, fill=body, outline=dark, width=0.7)
    R(24.8, 12.0, 27.4, 27.0, fill=body, outline=dark, width=0.7)
    # leher + cover
    R(12.6, 6.2, 19.4, 12.0, fill=body)
    R(10.8, 4.6, 21.2, 6.6, fill=body, outline=dark, width=0.6)
    # lifting eye
    E(16, 2.6, 1.8, 1.8, outline=dark, width=1.2)
    # disc miring di dalam
    d.line([(12.2 * u, 14.4 * u), (19.4 * u, 24.2 * u)], fill=steel,
           width=int(1.6 * u))
    # baut cover
    d.line([(13.0 * u, 4.4 * u), (13.0 * u, 6.2 * u)], fill=dark, width=int(0.8 * u))
    d.line([(19.0 * u, 4.4 * u), (19.0 * u, 6.2 * u)], fill=dark, width=int(0.8 * u))

    return im.resize((size, size), Image.LANCZOS)


for s in (24, 32):
    p = os.path.join(OUT, 'checkvalve%d.png' % s)
    draw(s).save(p)
    print(p)

a = draw(32)
b = draw(24)
sheet = Image.new('RGBA', (120, 60), (255, 255, 255, 255))
sheet.paste(a, (8, 14), a)
sheet.paste(b, (56, 18), b)
sheet.save(os.path.join(OUT, 'preview_icons.png'))
print('preview ok')
