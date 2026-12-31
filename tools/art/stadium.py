"""The stadium behind the menus, modelled here from nothing and path traced.
    blender -b -P stadium.py -- --paint=PAINT.png --out=OUT.png [--shot=hero|bowl] [--w=2560] [--samples=512]
Metres. The field runs along y, the camera looks towards +y."""
import bpy, sys, math, random
import numpy as np
from mathutils import Vector, Matrix, Euler

arg = dict(a[2:].split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
SHOT = arg.get("shot", "hero")
W = int(arg.get("w", 2560)); H = W * 9 // 16
rnd = random.Random(7); npr = np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
HX, HY, YD = 24.38, 54.86, 0.9144
BALL = Vector((0.0, 6.0, 0.112))

# ---- materials
def mat(name, color=(0.8, 0.8, 0.8), rough=0.5, metal=0.0, emit=None, power=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1); b.inputs["Emission Strength"].default_value = power
    return m, m.node_tree, b
def node(t, kind, **kw):
    n = t.nodes.new(kind)
    for k, v in kw.items(): setattr(n, k, v)
    return n
def ramp(t, stops):
    n = node(t, "ShaderNodeValToRGB"); e = n.color_ramp.elements
    while len(e) < len(stops): e.new(0.5)
    for el, (p, c) in zip(e, stops): el.position = p; el.color = (*c, 1)
    return n

def field_material(name, blades):
    m, t, b = mat(name, rough=0.45 if blades else 0.95)
    geo = node(t, "ShaderNodeNewGeometry")
    mp = node(t, "ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1 / (2 * HX), 1 / (2 * HY), 1)
    mp.inputs["Location"].default_value = (0.5, 0.5, 0)
    t.links.new(geo.outputs["Position"], mp.inputs[0])
    img = node(t, "ShaderNodeTexImage"); img.image = bpy.data.images.load(arg["paint"]); img.extension = "CLIP"
    img.image.colorspace_settings.name = "Non-Color"
    t.links.new(mp.outputs[0], img.inputs[0])
    # mown in five yard bands, one with the nap and one against it
    sep = node(t, "ShaderNodeSeparateXYZ"); t.links.new(geo.outputs["Position"], sep.inputs[0])
    w = node(t, "ShaderNodeMath", operation="MULTIPLY"); w.inputs[1].default_value = math.pi / (5 * YD)
    s = node(t, "ShaderNodeMath", operation="SINE"); g = node(t, "ShaderNodeMath", operation="GREATER_THAN"); g.inputs[1].default_value = 0
    t.links.new(sep.outputs[1], w.inputs[0]); t.links.new(w.outputs[0], s.inputs[0]); t.links.new(s.outputs[0], g.inputs[0])
    band = node(t, "ShaderNodeMix", data_type="RGBA")
    band.inputs[6].default_value = (0.030, 0.085, 0.018, 1); band.inputs[7].default_value = (0.055, 0.135, 0.028, 1)
    t.links.new(g.outputs[0], band.inputs[0])
    noise = node(t, "ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = 160 if blades else 3
    t.links.new(geo.outputs["Position"], noise.inputs["Vector"])
    vary = ramp(t, [(0.3, (0.5, 0.55, 0.45)), (0.7, (1.5, 1.35, 1.2))]); t.links.new(noise.outputs[0], vary.inputs[0])
    mul = node(t, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY"); mul.inputs[0].default_value = 1
    t.links.new(band.outputs[2], mul.inputs[6]); t.links.new(vary.outputs[0], mul.inputs[7])
    paint = node(t, "ShaderNodeMix", data_type="RGBA"); paint.inputs[7].default_value = (0.78, 0.79, 0.76, 1)
    wear = ramp(t, [(0.30, (0.35,) * 3), (0.52, (0.96,) * 3)]); t.links.new(noise.outputs[0], wear.inputs[0])
    f = node(t, "ShaderNodeMath", operation="MULTIPLY")
    t.links.new(img.outputs[0], f.inputs[0]); t.links.new(wear.outputs[0], f.inputs[1]); t.links.new(f.outputs[0], paint.inputs[0])
    t.links.new(mul.outputs[2], paint.inputs[6]); t.links.new(paint.outputs[2], b.inputs["Base Color"])
    if blades:
        b.inputs["Transmission Weight"].default_value = 0.0
        b.inputs["Subsurface Weight"].default_value = 0.0
        tr = node(t, "ShaderNodeBsdfTranslucent"); mx = node(t, "ShaderNodeMixShader"); mx.inputs[0].default_value = 0.35
        t.links.new(paint.outputs[2], tr.inputs[0]); t.links.new(b.outputs[0], mx.inputs[1]); t.links.new(tr.outputs[0], mx.inputs[2])
        t.links.new(mx.outputs[0], t.nodes["Material Output"].inputs[0])
    return m

def obj(name, verts, faces, m, smooth=False, loc=(0, 0, 0)):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces); me.update()
    for one in (m if isinstance(m, list) else [m]): me.materials.append(one)
    if smooth: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    o = bpy.data.objects.new(name, me); o.location = loc; sc.collection.objects.link(o); return o
def tube(name, pts, r, m, bezier=False):
    c = bpy.data.curves.new(name, "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = 6; c.use_fill_caps = True
    s = c.splines.new("POLY"); s.points.add(len(pts) - 1)
    for p, q in zip(s.points, pts): p.co = (*q, 1)
    s.use_smooth = True; c.materials.append(m)
    o = bpy.data.objects.new(name, c); sc.collection.objects.link(o); return o
def scatter(name, at, rot, child):
    """`child` at every point: one triangle each, so each has its own turn."""
    n = len(at); a = rot[:, None] + np.array([0, 2 * math.pi / 3, 4 * math.pi / 3])[None]
    v = np.zeros((n, 3, 3)); v[..., 0] = np.cos(a) * 0.01; v[..., 1] = np.sin(a) * 0.01; v += at[:, None]
    me = bpy.data.meshes.new(name); me.vertices.add(n * 3); me.vertices.foreach_set("co", v.ravel())
    me.loops.add(n * 3); me.loops.foreach_set("vertex_index", np.arange(n * 3)); me.polygons.add(n)
    me.polygons.foreach_set("loop_start", np.arange(n) * 3); me.update(calc_edges=True)
    o = bpy.data.objects.new(name, me); sc.collection.objects.link(o)
    o.instance_type = "FACES"; o.show_instancer_for_render = False; child.parent = o; return o

# ---- the field
earth = field_material("earth", False); blades = field_material("blades", True)
obj("ground", [(-HX - 12, -HY - 12, 0), (HX + 12, -HY - 12, 0), (HX + 12, HY + 12, 0), (-HX - 12, HY + 12, 0)], [(0, 1, 2, 3)], earth)
def patch(name, size, count, width, tall):
    x = npr.uniform(-size / 2, size / 2, (count, 2)); a = npr.uniform(0, 2 * math.pi, count); h = npr.uniform(0.55, 1, count) * tall
    lean = npr.normal(0, 0.32, (count, 2)) * h[:, None]; side = np.stack([np.cos(a), np.sin(a)], 1) * width / 2
    lv = []
    for k, (t, w) in enumerate(((0, 1), (0.45, 0.9), (0.8, 0.55))):
        c = x + lean * t ** 1.8
        for s in (-1, 1): lv.append(np.concatenate([c + s * side * w, (h * t)[:, None]], 1))
    lv.append(np.concatenate([x + lean, (h * 0.97)[:, None]], 1))
    v = np.stack(lv, 1).reshape(-1, 3); f = []
    for i in range(count):
        b = i * 7; f += [(b, b + 1, b + 3, b + 2), (b + 2, b + 3, b + 5, b + 4), (b + 4, b + 5, b + 6)]
    return obj(name, v, f, blades, True)
def lay(size, count, width, tall, inside, kinds):
    gx = np.arange(-HX - 6, HX + 6, size); gy = np.arange(-10, HY + 8, size)
    p = np.stack(np.meshgrid(gx, gy), -1).reshape(-1, 2); p = p[inside(p)]
    pick = npr.integers(0, kinds, len(p))
    for k in range(kinds):
        q = p[pick == k]
        scatter("turf%g_%d" % (size, k), np.concatenate([q, np.zeros((len(q), 1))], 1), npr.integers(0, 4, len(q)) * math.pi / 2,
                patch("p%g_%d" % (size, k), size * 1.06, count, width, tall))
if SHOT == "hero":
    near = lambda p: (np.abs(p[:, 0]) < 4) & (p[:, 1] > 4) & (p[:, 1] < 11)
    lay(0.25, 1300, 0.0032, 0.042, near, 6)
    lay(1.0, 5000, 0.007, 0.042, lambda p: ~near(p) & (p[:, 1] > 4) & (p[:, 1] < 60), 4)

# ---- the ball
def leather():
    m, t, b = mat("leather", rough=0.42)
    co = node(t, "ShaderNodeTexCoord"); vor = node(t, "ShaderNodeTexVoronoi"); vor.inputs["Scale"].default_value = 430
    t.links.new(co.outputs["Object"], vor.inputs["Vector"])
    big = node(t, "ShaderNodeTexNoise"); big.inputs["Scale"].default_value = 22; big.inputs["Detail"].default_value = 8
    t.links.new(co.outputs["Object"], big.inputs["Vector"])
    col = ramp(t, [(0.3, (0.085, 0.022, 0.010)), (0.7, (0.21, 0.062, 0.026))]); t.links.new(big.outputs[0], col.inputs[0])
    pit = ramp(t, [(0.0, (1.15,) * 3), (0.75, (0.45,) * 3)]); t.links.new(vor.outputs[0], pit.inputs[0])
    mul = node(t, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY"); mul.inputs[0].default_value = 0.8
    t.links.new(col.outputs[0], mul.inputs[6]); t.links.new(pit.outputs[0], mul.inputs[7]); t.links.new(mul.outputs[2], b.inputs["Base Color"])
    bump = node(t, "ShaderNodeBump", invert=True); bump.inputs["Strength"].default_value = 0.75; bump.inputs["Distance"].default_value = 0.0009
    t.links.new(vor.outputs[0], bump.inputs["Height"]); t.links.new(bump.outputs[0], b.inputs["Normal"])
    rr = ramp(t, [(0.3, (0.34,) * 3), (0.75, (0.6,) * 3)]); t.links.new(big.outputs[0], rr.inputs[0]); t.links.new(rr.outputs[0], b.inputs["Roughness"])
    return m
HALF, FAT = 0.142, 0.0865
RHO = (HALF ** 2 + FAT ** 2) / (2 * FAT)
def girth(x):
    r = math.sqrt(max(RHO ** 2 - x * x, 0)) - (RHO - FAT)
    end = max(0.0, (HALF - 0.004 - abs(x)))
    return min(r + 0.002, math.sqrt(end * 0.05)) if end < 0.012 else r + 0.002
def on_ball(x, a, up=0.0): r = girth(x) + up; return (x, r * math.sin(a), r * math.cos(a))
if SHOT == "hero":
    NX, NA = 260, 512
    xs = [-(HALF - 0.004) * math.cos(math.pi * i / NX) for i in range(NX + 1)]
    v, f = [], []
    for x in xs:
        for j in range(NA):
            a = 2 * math.pi * j / NA
            off = min(abs((a - k * math.pi / 2 + math.pi) % (2 * math.pi) - math.pi) for k in range(4)) * girth(x)
            v.append(on_ball(x, a, -0.0016 * math.exp(-(off / 0.0013) ** 2)))
    for i in range(NX):
        for j in range(NA): f.append((i * NA + j, i * NA + (j + 1) % NA, (i + 1) * NA + (j + 1) % NA, (i + 1) * NA + j))
    ball = obj("ball", v, f, leather(), True)
    lace, lt, lb = mat("lace", (0.80, 0.78, 0.72), 0.6)
    ln = node(lt, "ShaderNodeTexNoise"); ln.inputs["Scale"].default_value = 900; lbmp = node(lt, "ShaderNodeBump"); lbmp.inputs["Distance"].default_value = 0.0005
    lt.links.new(ln.outputs[0], lbmp.inputs["Height"]); lt.links.new(lbmp.outputs[0], lb.inputs["Normal"])
    parts = []
    for side in (-0.0045, 0.0045):
        parts.append(tube("run", [on_ball(x, side / girth(x), 0.0012) for x in np.linspace(-0.052, 0.052, 40)], 0.0017, lace))
    for k in range(8):
        x = -0.047 + k * 0.094 / 7
        parts.append(tube("cross", [on_ball(x + rnd.uniform(-.0006, .0006), a / girth(x), 0.0034 - 0.0040 * (abs(a) / 0.0165) ** 6) for a in np.linspace(-0.0165, 0.0165, 21)], 0.0025, lace))
    for o in parts: o.parent = ball
    ball.location = BALL; ball.rotation_euler = Euler((math.radians(38), math.radians(-9), math.radians(-24)), "XYZ")

# ---- the bowl: rounded rectangles, each further out and higher than the last
concrete, _, _ = mat("concrete", (0.11, 0.12, 0.14), 0.85)
dark, _, _ = mat("dark", (0.02, 0.025, 0.035), 0.6)
steel, _, _ = mat("steel", (0.10, 0.11, 0.13), 0.5, 0.6)
def ring(d, step):
    a, b, r = HX + 9, HY + 7, 16.0
    pts, nrm = [], []
    def seg(p, q, n):
        c = max(1, int((Vector(q) - Vector(p)).length / step))
        for i in range(c): pts.append(Vector(p).lerp(Vector(q), i / c)); nrm.append(Vector(n))
    def arc(cx, cy, a0):
        R = r + d; c = max(2, int(R * math.pi / 2 / step))
        for i in range(c):
            t = a0 + math.pi / 2 * i / c; n = Vector((math.cos(t), math.sin(t))); pts.append(Vector((cx, cy)) + n * R); nrm.append(n)
    ax, by = a - r, b - r
    seg((a + d, -by), (a + d, by), (1, 0)); arc(ax, by, 0); seg((ax, b + d), (-ax, b + d), (0, 1)); arc(-ax, by, math.pi / 2)
    seg((-a - d, by), (-a - d, -by), (-1, 0)); arc(-ax, -by, math.pi); seg((-ax, -b - d), (ax, -b - d), (0, -1)); arc(ax, -by, 3 * math.pi / 2)
    return pts, nrm
def loft(name, profile, m, step=2.0):
    base, _ = ring(0, step); _, nrm = ring(0, step); n = len(base)
    v = [(p.x + q.x * d, p.y + q.y * d, z) for d, z in profile for p, q in zip(base, nrm)]
    f = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(profile) - 1) for j in range(n)]
    return obj(name, v, f, m)
def deck(d, z, rows, tread, rise):
    p = [(d, z)]
    for i in range(rows): p += [(d + i * tread, z + (i + 1) * rise), (d + (i + 1) * tread, z + (i + 1) * rise)]
    return p
LOWER = (0.0, 1.3, 26, 0.85, 0.42); CLUB = (21.0, 14.0, 9, 0.9, 0.55); UPPER = (25.5, 21.5, 26, 0.85, 0.62)
seats = []
for name, dk in (("lower", LOWER), ("club", CLUB), ("upper", UPPER)):
    loft(name, deck(*dk), concrete)
    d, z, rows, tread, rise = dk
    for i in range(rows):
        pts, nrm = ring(d + (i + 0.55) * tread, 0.56)
        for k, (p, q) in enumerate(zip(pts, nrm)):
            if k % 38 < 3 or p.y < -30 and SHOT == "hero" or rnd.random() < 0.05: continue
            seats.append((p.x + rnd.uniform(-.06, .06), p.y + rnd.uniform(-.06, .06), z + (i + 1) * rise, math.atan2(-q.y, -q.x) + rnd.uniform(-.4, .4)))
loft("wall", [(-0.3, 0), (-0.3, 1.35), (0, 1.35)], dark)
loft("face1", [(LOWER[2] * .85, 12.2), (LOWER[2] * .85, 15), (21, 14.0)], dark)
loft("face2", [(21, 12.6), (20.6, 12.6), (20.6, 14.0), (21, 14.9)], dark)
loft("face3", [(29.5, 20), (25.2, 20), (25.2, 21.4), (25.5, 22.4)], dark)
loft("rim", [(47.6, 37.6), (47.6, 39.6), (48.4, 39.6), (48.4, 0)], dark)
# lit glass between the decks
glass, _, _ = mat("suites", (0.02, 0.02, 0.03), 0.2, emit=(1.0, 0.72, 0.42), power=0.9)
loft("suites", [(29.0, 18.1), (29.0, 19.6)], glass)
# ribbon boards
def ribbon():
    m, t, b = mat("ribbon", (0, 0, 0), 0.4)
    geo = node(t, "ShaderNodeNewGeometry"); sep = node(t, "ShaderNodeSeparateXYZ"); t.links.new(geo.outputs["Position"], sep.inputs[0])
    add = node(t, "ShaderNodeMath", operation="ADD"); t.links.new(sep.outputs[0], add.inputs[0]); t.links.new(sep.outputs[1], add.inputs[1])
    mu = node(t, "ShaderNodeMath", operation="MULTIPLY"); mu.inputs[1].default_value = 1 / 22; t.links.new(add.outputs[0], mu.inputs[0])
    fr = node(t, "ShaderNodeMath", operation="FRACT"); t.links.new(mu.outputs[0], fr.inputs[0])
    c = ramp(t, [(0.0, (0.62, 0.006, 0.018)), (0.62, (0.62, 0.006, 0.018)), (0.625, (0.9, 0.9, 0.95)), (0.64, (0.012, 0.02, 0.05)), (0.985, (0.012, 0.02, 0.05)), (0.986, (0.9, 0.9, 0.95))])
    c.color_ramp.interpolation = "CONSTANT"; t.links.new(fr.outputs[0], c.inputs[0]); t.links.new(c.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.75
    return m
rib = ribbon()
loft("ribbon1", [(20.55, 12.75), (20.55, 13.85)], rib); loft("ribbon2", [(25.15, 20.2), (25.15, 21.2)], rib)

# ---- the crowd: a body, a head and arms, eight ways, dressed by chance
def crowd_mat():
    m, t, b = mat("clothes", rough=0.85); oi = node(t, "ShaderNodeObjectInfo")
    pal = [(0.42, 0.012, 0.022), (0.55, 0.55, 0.56), (0.30, 0.01, 0.02), (0.012, 0.025, 0.09), (0.62, 0.61, 0.58), (0.02, 0.02, 0.025), (0.50, 0.03, 0.03), (0.10, 0.11, 0.13), (0.02, 0.05, 0.16), (0.36, 0.30, 0.22)]
    pal = [tuple(v * 0.62 for v in p) for p in pal]  # the stands sit in the dark, the field does not
    c = ramp(t, [(i / len(pal), p) for i, p in enumerate(pal)]); c.color_ramp.interpolation = "CONSTANT"
    t.links.new(oi.outputs["Random"], c.inputs[0]); t.links.new(c.outputs[0], b.inputs["Base Color"]); return m
def skin_mat():
    m, t, b = mat("skin", rough=0.6); oi = node(t, "ShaderNodeObjectInfo"); mu = node(t, "ShaderNodeMath", operation="MULTIPLY"); mu.inputs[1].default_value = 7.31
    fr = node(t, "ShaderNodeMath", operation="FRACT"); t.links.new(oi.outputs["Random"], mu.inputs[0]); t.links.new(mu.outputs[0], fr.inputs[0])
    c = ramp(t, [(0, (0.48, 0.27, 0.18)), (0.5, (0.30, 0.15, 0.09)), (1, (0.07, 0.035, 0.022))]); t.links.new(fr.outputs[0], c.inputs[0]); t.links.new(c.outputs[0], b.inputs["Base Color"]); return m
clothes, skin = crowd_mat(), skin_mat()
hair, _, _ = mat("hair", (0.03, 0.02, 0.015), 0.8)
def person(kind):
    v, f, mi = [], [], []
    def blob(c, r, m, turn=None, seg=10, rings=7):
        b0 = len(v)
        for i in range(rings + 1):
            t = math.pi * i / rings
            for j in range(seg):
                a = 2 * math.pi * j / seg; p = Vector((r[0] * math.sin(t) * math.cos(a), r[1] * math.sin(t) * math.sin(a), r[2] * math.cos(t)))
                if turn: p = turn @ p
                v.append(p + Vector(c))
        for i in range(rings):
            for j in range(seg): f.append((b0 + i * seg + j, b0 + (i + 1) * seg + j, b0 + (i + 1) * seg + (j + 1) % seg, b0 + i * seg + (j + 1) % seg)); mi.append(m)
    def limb(p, q, r, m):
        p, q = Vector(p), Vector(q); d = q - p
        blob((p + q) / 2, (r, r, d.length / 2 + r * 0.6), m, d.to_track_quat("Z", "Y").to_matrix(), 7, 5)
    up = 0.45 if kind % 4 else 0.0  # most are on their feet
    limb((0, .1, 0), (0, .1, .5 + up * .8), .085, 2); limb((0, -.1, 0), (0, -.1, .5 + up * .8), .085, 2)
    z = 0.42 + up
    blob((0, 0, z + .32), (.13, .21, .34), 0); blob((.01, 0, z + .80), (.10, .085, .125), 1); blob((-.02, 0, z + .84), (.105, .092, .11), 0 if kind in (1, 5) else 2)
    for s in (-1, 1):
        sh = Vector((0, s * .2, z + .55)); raised = kind in (2, 6) or kind == 3 and s > 0
        el = sh + (Vector((.06, s * .1, .26)) if raised else Vector((.12, s * .06, -.24))); ha = el + (Vector((.04, -s * .04, .27)) if raised else Vector((.2, -s * .1, .06)))
        limb(sh, el, .055, 0); limb(el, ha, .042, 1)
    o = obj("fan%d" % kind, v, f, [clothes, skin, hair], True); o.data.polygons.foreach_set("material_index", mi); return o
seats = np.array(seats); kind = npr.integers(0, 8, len(seats))
for k in range(8):
    s = seats[kind == k]
    # A face instance's x axis runs along the first edge, so turn back by its slant.
    scatter("crowd%d" % k, s[:, :3], s[:, 3] - math.radians(150), person(k))
flash, _, _ = mat("flash", (0, 0, 0), emit=(0.85, 0.93, 1.0), power=160)
for i in npr.choice(len(seats), 90 if SHOT == "hero" else 260, replace=False):
    x, y, z, _ = seats[i]; c = Vector((x, y, z + 1.55)) - Vector((x, y - 5, 0)).normalized() * 0.4; r = rnd.uniform(0.03, 0.085)
    obj("flash", [c + Vector((r * a, 0, r * b)) for a, b in ((-1, 0), (0, -1), (1, 0), (0, 1))], [(0, 1, 2, 3)], flash)
print("crowd", len(seats))

# ---- goal posts
yellow, _, _ = mat("yellow", (0.85, 0.52, 0.02), 0.35)
for s in (1, -1):
    y = s * HY; bend = [(0, y + s * (2.0 - 2.0 * math.sin(t)), 1.6 + 1.45 * (1 - math.cos(t))) for t in np.linspace(0, math.pi / 2, 14)]
    tube("neck", [(0, y + s * 2, 0)] + bend, 0.085, yellow)
    tube("bar", [(-2.82, y, 3.05), (2.82, y, 3.05)], 0.08, yellow)
    for x in (-2.82, 2.82): tube("post", [(x, y, 3.05), (x, y, 13.7)], 0.055, yellow)
    pad, _, _ = mat("pad", (0.30, 0.008, 0.015), 0.5); tube("pad", [(0, y + s * 2, 0), (0, y + s * 2, 1.9)], 0.2, pad)
pyl, _, _ = mat("pylon", (0.9, 0.16, 0.01), 0.5)
for x in (-HX, HX): tube("pylon", [(x, 50 * YD, 0), (x, 50 * YD, 0.45)], 0.05, pyl)

# ---- the lights
lamp, _, _ = mat("lamp", (0, 0, 0), emit=(0.86, 0.93, 1.0), power=float(arg.get("lamp", 300)))
def bank(x, y, aim=(0, 5, 0), cols=11, rows=5, power=1.0):
    top = Vector((x, y, 46.0)); d = (Vector(aim) - top).normalized(); q = d.to_track_quat("-Z", "Y")
    for dx in (-2.2, 2.2): tube("mast", [(x + dx * (abs(y) > 60) , y + dx * (abs(y) <= 60), 30), (x + dx * (abs(y) > 60), y + dx * (abs(y) <= 60), 44)], 0.28, steel)
    v, f, mi = [], [], []
    R = q.to_matrix()
    def disc(c, r, m, n=18):
        b0 = len(v); v.extend(top + R @ (Vector(c) + Vector((r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), 0))) for i in range(n)); f.append(tuple(range(b0, b0 + n))); mi.append(m)
    w, h = cols * 1.12, rows * 1.12
    b0 = len(v); v.extend(top + R @ Vector(p) for p in ((-w / 2, -h / 2, .15), (w / 2, -h / 2, .15), (w / 2, h / 2, .15), (-w / 2, h / 2, .15))); f.append((b0, b0 + 1, b0 + 2, b0 + 3)); mi.append(1)
    for i in range(cols):
        for j in range(rows): disc(((i - (cols - 1) / 2) * 1.12, (j - (rows - 1) / 2) * 1.12, 0), 0.40, 0)
    o = obj("bank", v, f, [lamp, steel]); o.data.polygons.foreach_set("material_index", mi)
    o.visible_diffuse = o.visible_glossy = o.visible_volume_scatter = False
    l = bpy.data.lights.new("flood", "SPOT"); l.energy = 260000 * power; l.color = (0.88, 0.94, 1.0); l.spot_size = math.radians(74); l.spot_blend = 0.6; l.shadow_soft_size = 2.4
    lo = bpy.data.objects.new("flood", l); lo.location = top + d * 0.8; lo.rotation_mode = "QUATERNION"; lo.rotation_quaternion = q; sc.collection.objects.link(lo)
for x, y in ((-46, 108), (46, 108), (-82, 60), (82, 60), (-82, 5), (82, 5), (-82, -50), (82, -50), (-40, -108), (40, -108)):
    bank(x, y, power=(1.9 if y > 100 else 1.0 if y > 0 else 0.45) if SHOT == "hero" else 1.0)

# ---- night air
world = bpy.data.worlds.new("night"); sc.world = world; world.use_nodes = True
bg = world.node_tree.nodes["Background"]; bg.inputs[0].default_value = (0.010, 0.022, 0.060, 1); bg.inputs[1].default_value = 0.55
air = bpy.data.materials.new("air"); air.use_nodes = True; at = air.node_tree; at.nodes.clear()
vs = node(at, "ShaderNodeVolumeScatter"); vs.inputs["Color"].default_value = (0.75, 0.86, 1.0, 1); vs.inputs["Anisotropy"].default_value = 0.55
vs.inputs["Density"].default_value = float(arg.get("haze", 0.0008)); mo = node(at, "ShaderNodeOutputMaterial"); at.links.new(vs.outputs[0], mo.inputs["Volume"])
B = [(-130, -150, -1), (130, -150, -1), (130, 150, -1), (-130, 150, -1), (-130, -150, 75), (130, -150, 75), (130, 150, 75), (-130, 150, 75)]
obj("air", B, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], air)

# ---- the camera
cam = bpy.data.cameras.new("cam"); co = bpy.data.objects.new("cam", cam); sc.collection.objects.link(co); sc.camera = co
def look(at, to): co.location = at; co.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
if SHOT == "hero":
    cam.lens = 24; co.location = (-0.155, 5.02, 0.150); co.rotation_euler = (math.pi / 2, 0, 0); cam.shift_y = 0.045
    cam.dof.use_dof = True; cam.dof.focus_distance = 0.93; cam.dof.aperture_fstop = float(arg.get("fstop", 6.3)); cam.clip_start = 0.01
else:
    cam.lens = 24; look((-30, -52, 24), (6, 20, 7))
cam.clip_end = 600

# ---- render, then let the lamps bloom before the film curve
sc.render.engine = "CYCLES"; pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "OPTIX"; pr.get_devices()
for d in pr.devices: d.use = d.type == "OPTIX"
cy = sc.cycles; cy.device = "GPU"; cy.samples = int(arg.get("samples", 512)); cy.use_adaptive_sampling = True; cy.adaptive_threshold = 0.012
cy.use_denoising = True; cy.denoiser = "OPENIMAGEDENOISE"; cy.max_bounces = 6; cy.volume_bounces = 1; cy.sample_clamp_indirect = 6; cy.caustics_reflective = cy.caustics_refractive = False
sc.render.resolution_x, sc.render.resolution_y = W, H; sc.render.resolution_percentage = 100
out = arg["out"]; sc.render.image_settings.file_format = "OPEN_EXR"; sc.render.image_settings.color_depth = "16"; sc.render.filepath = out + ".exr"
bpy.ops.render.render(write_still=True)
exec(compile(open(__file__.replace("stadium.py", "grade.py")).read(), "grade", "exec"))
