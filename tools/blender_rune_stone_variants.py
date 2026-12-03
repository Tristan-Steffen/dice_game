"""Fumble: der RUNENSTEIN, drei Entwürfe für den Datenträger der Runen-Karte (2026-12-03).
Umriß (1,62 × 1,08), Netz (liegendes Kreuz, Zelle 0,33) und Dicke (≤ 0,1512) wie im Spiel.
Hell ist allein das Netz; die Zeichen im Stein sind eingeschlagen und matt.
  JETZT (Tontafel KEILSCHRIFT) | A · GRANIT | B · SCHIEFER | C · BASALT

Aufruf (kopflos):
  blender -b -P tools/blender_rune_stone_variants.py -- <ausgabe-ordner>
"""
import bpy, math, os, random, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_data_media_set as ms
import blender_data_media_real as real

led, box = dm.led, dm.box
glow, top, seg = dm.glow, dm.top, dm.seg
L, W, C, POS = ms.L, ms.W, ms.C, ms.POS
in_net = ms.in_net
TT = 0.12

# Die vier Futhark-Zeichen in Zeichen-Koordinaten (-1..1, y nach oben).
FUTHARK = {
    "ehwaz": [(-0.64, -0.88, -0.64, 0.88), (-0.64, 0.88, 0.0, 0.2), (0.0, 0.2, 0.64, 0.88),
              (0.64, 0.88, 0.64, -0.88)],
    "algiz": [(0.0, -0.88, 0.0, 0.88), (0.0, -0.04, -0.72, 0.8), (0.0, -0.04, 0.72, 0.8)],
    "jera": [(-0.12, 0.88, -0.72, 0.4), (-0.72, 0.4, -0.12, -0.08), (0.12, 0.08, 0.72, -0.4),
             (0.72, -0.4, 0.12, -0.88)],
    "perthro": [(-0.52, -0.88, -0.52, 0.88), (-0.52, 0.88, 0.08, 0.32), (0.08, 0.32, 0.68, 0.84),
                (-0.52, -0.88, 0.08, -0.32), (0.08, -0.32, 0.68, -0.84)],
}
ORDER = ["ehwaz", "algiz", "jera", "perthro"]


def glyph(parent, name, fr, x, y, s, key, w, material):
    for k, (a0, b0, a1, b1) in enumerate(FUTHARK[key]):
        seg(parent, "%s_%d" % (name, k), fr, x + a0 * s, y + b0 * s, x + a1 * s, y + b1 * s, w,
            material)


def net_tiles(parent, rnd, z, key="rune"):
    """Das Netz wie im Spiel: dunkle Zellen, die belegten tragen ihr Futhark-Zeichen hell."""
    glaze = led.mat("Netz_Grund", (0.012, 0.013, 0.02), 0.0, 0.3, clearcoat=0.25)
    void = led.mat("Netz_leer", (0.01, 0.011, 0.016), 0.0, 0.85)
    signs = [rnd.choice(ORDER) for _ in range(6)]
    signs[rnd.randrange(6)] = None
    for i, (x, y) in enumerate(POS):
        led.rounded_box(parent, "Zelle%d" % i, (C * 0.86, C * 0.86, 0.016), (x, y, z + 0.002),
                        glaze if signs[i] else void, C * 0.1, 0.004, 4)
        if signs[i]:
            glyph(parent, "Zeichen%d" % i, top(z + 0.0105), x, y, C * 0.3, signs[i], C * 0.06,
                  glow(key, 2.6))


def stone_mat(name, dark, light, speck, speck_share, rough, scale=9.0, layered=False):
    """Stein: großflächige Wolken zwischen zwei Tönen, Körner einer dritten Farbe."""
    if name in led._mats:
        return led._mats[name]
    m = led.mat(name, dark, 0.0, rough)
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    cloud = nt.nodes.new("ShaderNodeTexWave" if layered else "ShaderNodeTexNoise")
    if layered:
        cloud.wave_type = "BANDS"
        cloud.bands_direction = "Y"
        cloud.inputs["Scale"].default_value = 3.0
        cloud.inputs["Distortion"].default_value = 6.0
        cloud.inputs["Detail"].default_value = 4.0
    else:
        cloud.inputs["Scale"].default_value = scale
        cloud.inputs["Detail"].default_value = 4.0
    nt.links.new(tc.outputs["Object"], cloud.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.3
    ramp.color_ramp.elements[0].color = (*dark, 1)
    ramp.color_ramp.elements[1].position = 0.75
    ramp.color_ramp.elements[1].color = (*light, 1)
    nt.links.new(cloud.outputs["Fac"] if layered else cloud.outputs["Fac"], ramp.inputs[0])
    grain = nt.nodes.new("ShaderNodeTexVoronoi")
    grain.inputs["Scale"].default_value = 90.0
    nt.links.new(tc.outputs["Object"], grain.inputs["Vector"])
    cut = nt.nodes.new("ShaderNodeValToRGB")
    cut.color_ramp.elements[0].position = 0.0
    cut.color_ramp.elements[0].color = (1, 1, 1, 1)
    cut.color_ramp.elements[1].position = speck_share
    cut.color_ramp.elements[1].color = (0, 0, 0, 1)
    nt.links.new(grain.outputs["Distance"], cut.inputs[0])
    mix = nt.nodes.new("ShaderNodeMixRGB")
    mix.inputs["Color2"].default_value = (*speck, 1)
    nt.links.new(cut.outputs[0], mix.inputs["Fac"])
    nt.links.new(ramp.outputs[0], mix.inputs["Color1"])
    nt.links.new(mix.outputs[0], p.inputs["Base Color"])
    pores = nt.nodes.new("ShaderNodeTexNoise")
    pores.inputs["Scale"].default_value = 220.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.08
    nt.links.new(tc.outputs["Object"], pores.inputs["Vector"])
    nt.links.new(pores.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], p.inputs["Normal"])
    return m


def carved_field(parent, rnd, z, groove, size=0.06, step=0.15, pad=0.6, rim=0.08):
    """Eingeschlagene Zeichen in Reihen über die freien Felder, matt und dunkel."""
    y = W * 0.5 - rim - size
    k = 0
    while y > -W * 0.5 + rim + size * 0.5:
        x = -L * 0.5 + rim + size
        while x < L * 0.5 - rim - size * 0.5:
            if not in_net(x, y, pad):
                glyph(parent, "Ritz%d" % k, top(z + 0.0006), x, y, size, rnd.choice(ORDER),
                      size * 0.22, groove)
                k += 1
            x += step
        y -= step * 1.05


def inscription_band(parent, rnd, z, groove, border, inset=0.07, size=0.034):
    """Das Schriftband eines Runensteins: zwei Linien rings um den Rand, dazwischen Zeichen."""
    led.frame_ring(parent, "BandAussen", (L - inset, W - inset), (L - inset - 0.012, W - inset - 0.012),
                   z + 0.001, 0.003, border, 0.06, y=0)
    inner = inset + size * 2.0 + 0.04
    led.frame_ring(parent, "BandInnen", (L - inner, W - inner), (L - inner - 0.012, W - inner - 0.012),
                   z + 0.001, 0.003, border, 0.05, y=0)
    mid = (inset + inner) * 0.25 + 0.003
    fr = top(z + 0.0006)
    k = 0
    for x0, x1, y in ((-L * 0.5 + 0.16, L * 0.5 - 0.16, W * 0.5 - mid),
                      (-L * 0.5 + 0.16, L * 0.5 - 0.16, -W * 0.5 + mid)):
        x = x0
        while x <= x1:
            glyph(parent, "Band%d" % k, fr, x, y, size, rnd.choice(ORDER), size * 0.24, groove)
            k += 1
            x += size * 2.2
    for x, y0, y1 in ((-L * 0.5 + mid, -W * 0.5 + 0.16, W * 0.5 - 0.16),
                      (L * 0.5 - mid, -W * 0.5 + 0.16, W * 0.5 - 0.16)):
        y = y0
        while y <= y1:
            glyph(parent, "Band%d" % k, fr, x, y, size, rnd.choice(ORDER), size * 0.24, groove)
            k += 1
            y += size * 2.2


def stone_granit(parent, seed=4):
    """GRANIT: dunkelgrauer, gesprenkelter Block mit gefaster Kante, Zeichen in Reihen geschlagen."""
    rnd = random.Random(seed)
    stone = stone_mat("Granit", (0.07, 0.072, 0.08), (0.17, 0.17, 0.18), (0.55, 0.53, 0.5), 0.07, 0.7)
    led.rounded_box(parent, "Stein", (L - 0.01, W - 0.01, TT), (0, 0, TT * 0.5), stone, 0.05, 0.03)
    groove = led.mat("Granit_Ritz", (0.025, 0.025, 0.03), 0.0, 0.95)
    carved_field(parent, rnd, TT, groove)
    net_tiles(parent, rnd, TT)


def stone_schiefer(parent, seed=4):
    """SCHIEFER: dünne Platte mit abgeschlagenen Ecken, ein Schriftband wie auf einem Runenstein."""
    rnd = random.Random(seed)
    t = TT - 0.03
    stone = stone_mat("Schiefer", (0.06, 0.07, 0.08), (0.085, 0.098, 0.11), (0.2, 0.23, 0.26), 0.02,
                      0.8, layered=True)
    body = led.rounded_box(parent, "Platte", (L - 0.006, W - 0.006, t), (0, 0, t * 0.5), stone, 0.02,
                           0.012)
    for k, (x, y, rot, s) in enumerate(((0.82, 0.55, 30, 0.16), (-0.83, -0.56, 55, 0.14),
                                        (-0.81, 0.55, -35, 0.1))):
        bpy.ops.mesh.primitive_cube_add(size=s, location=(x, y, t * 0.5),
                                        rotation=(0.15, 0.1, math.radians(rot)))
        chip = bpy.context.active_object
        chip.name = "Bruch%d" % k
        chip.parent = parent
        chip.data.materials.append(stone)
        led.cut(body, chip)
    groove = led.mat("Schiefer_Ritz", (0.02, 0.022, 0.026), 0.0, 0.95)
    border = led.mat("Schiefer_Linie", (0.03, 0.033, 0.04), 0.0, 0.9)
    inscription_band(parent, rnd, t, groove, border)
    net_tiles(parent, rnd, t)


def stone_basalt(parent, seed=4):
    """BASALT: polierter schwarzer Stein, scharfe Kanten, die Zeichen als schwach glimmende Fugen."""
    rnd = random.Random(seed)
    stone = stone_mat("Basalt", (0.018, 0.018, 0.022), (0.045, 0.045, 0.052), (0.09, 0.09, 0.1), 0.03,
                      0.22, scale=4.0)
    led.rounded_box(parent, "Stein", (L - 0.008, W - 0.008, TT), (0, 0, TT * 0.5), stone, 0.012, 0.006)
    ember = led.mat("Basalt_Fuge", (0.32, 0.22, 0.04), 0.0, 0.6, 0.12)
    led.frame_ring(parent, "Fuge", (L - 0.05, W - 0.05), (L - 0.064, W - 0.064), TT + 0.001, 0.003,
                   ember, 0.03, y=0)
    carved_field(parent, rnd, TT, ember, size=0.05, step=0.16)
    net_tiles(parent, rnd, TT)


SETS = [("JETZT · TONTAFEL", lambda p: real.tablet_keilschrift(p, 4)),
        ("A · GRANIT", stone_granit), ("B · SCHIEFER", stone_schiefer), ("C · BASALT", stone_basalt)]


def view(flat):
    cam, aim = dm.empty_stage()
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = 1600, 1000
    for (title, fn), (x, y) in zip(SETS, real.SPOTS):
        dm.build(fn, title, (x, y, 0.001))
        ms.label(title, x, y - 0.64, 0.075)
    if flat:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = 4.5
        aim.location = (0, -0.04, 0)
        cam.location = (0, -0.04, 12)
    else:
        aim.location = (0, -0.22, 0.0)
        cam.location = (0.3, -5.6, 4.6)
        cam.data.lens = 50


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    for name, flat in (("runenstein_draufsicht", True), ("runenstein_schraeg", False)):
        view(flat)
        bpy.context.scene.eevee.taa_render_samples = 48
        bpy.context.scene.render.filepath = os.path.join(out, name + ".png")
        bpy.ops.render.render(write_still=True)
        print("gerendert", name)
    print("ok")
