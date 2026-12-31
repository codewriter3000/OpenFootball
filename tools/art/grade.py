"""Bloom, exposure and the film curve for a render from stadium.py. Runs at its end, or alone:
    blender -b -P grade.py -- --out=OUT.png   (reads OUT.png.exr)"""
import bpy, sys
import numpy as np
arg = dict(a[2:].split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
src = bpy.data.images.load(arg["out"] + ".exr"); w, h = src.size
px = np.empty(w * h * 4, np.float32); src.pixels.foreach_get(px); px = px.reshape(h, w, 4); rgb = np.minimum(px[..., :3], 60)
hot = np.maximum(rgb - 1.6, 0); pad = w // 4
hot = np.pad(hot, ((pad, pad), (pad, pad), (0, 0)))
yy, xx = np.mgrid[:hot.shape[0], :hot.shape[1]]; r = np.hypot(yy - hot.shape[0] // 2, xx - hot.shape[1] // 2) * 2560 / w
glow = np.zeros_like(rgb)
for size, amount in ((9, 0.10), (45, 0.045), (190, 0.022)):
    k = 1 / (1 + (r / size) ** 2) ** 1.6; k /= k.sum(); F = np.fft.rfft2(np.fft.ifftshift(k))
    for c in range(3): glow[..., c] += amount * np.fft.irfft2(np.fft.rfft2(hot[..., c]) * F, hot.shape[:2])[pad:-pad, pad:-pad]
out = rgb + np.maximum(glow, 0) * np.array([0.82, 0.93, 1.12])
# sink the haze to a navy black, and leave the highlights where they are
black = np.array([0.050, 0.044, 0.030]) * float(arg.get("black", 1)); t = np.clip(out / 0.5, 0, 1); out = np.maximum(out - black * (1 - t * t), 0.0015)
y = out @ np.array([.2126, .7152, .0722]); out = y[..., None] + (out - y[..., None]) * 1.12
px[..., :3] = np.maximum(out, 0); px[..., 3] = 1
img = bpy.data.images.new("graded", w, h, float_buffer=True); img.colorspace_settings.name = "Linear Rec.709"; img.pixels.foreach_set(px.ravel())
sc = bpy.context.scene; v = sc.view_settings; v.view_transform = "AgX"; v.look = "AgX - Medium High Contrast"; v.exposure = float(arg.get("exposure", 0.0))
f = sc.render.image_settings; f.file_format = "PNG"; f.color_depth = "8"; f.color_mode = "RGB"; img.save_render(arg["out"], scene=sc)
lum = px[..., :3] @ np.array([.2126, .7152, .0722]); print("GRADED", w, h, "median", float(np.median(lum)), "p95", float(np.percentile(lum, 95)))
