"""The paint on the field, as a mask for stadium.py. Needs Pillow.
    python3 field_paint.py OUT.png FONT.ttf"""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
PX = 50  # to the metre
YD = 0.9144
W, L = 53.333 * YD, 120 * YD
img = Image.new("L", (int(W * PX), int(L * PX)), 0)
d = ImageDraw.Draw(img)
def box(x0, y0, x1, y1, v=255):  # metres from the middle of the field, y towards the far goal
    d.rectangle([(x0 + W / 2) * PX, (L / 2 - y1) * PX, (x1 + W / 2) * PX, (L / 2 - y0) * PX], fill=v)
line = 0.051
for yd in range(-50, 51, 5):
    box(-W / 2, yd * YD - line, W / 2, yd * YD + line)
for yd in range(-50, 51):
    for x in (-W / 2 + 0.3, W / 2 - 0.9, -2.82 - 0.6, 2.82):
        box(x, yd * YD - line, x + 0.6, yd * YD + line)
box(-W / 2, 50 * YD - 0.1, W / 2, 50 * YD + 0.1)
font = ImageFont.truetype(sys.argv[2], int(2.5 * PX))
for yd in range(-40, 41, 10):
    n = str(50 - abs(yd))
    for side in (-1, 1):
        t = Image.new("L", (int(4.4 * PX), int(2.6 * PX)), 0)
        td = ImageDraw.Draw(t)
        for ch, cx in zip(n, (1.2, 3.2)):
            td.text((cx * PX, 1.3 * PX), ch, font=font, fill=255, anchor="mm")
        t = t.rotate(90 * side, expand=True)
        cx, cy = (side * (W / 2 - 9.5) + W / 2) * PX, (L / 2 - yd * YD) * PX
        img.paste(255, (int(cx - t.width / 2), int(cy - t.height / 2)), t)
img.filter(ImageFilter.GaussianBlur(0.8)).save(sys.argv[1])
