"""Build a PrusaSlicer project (.3mf) for every poem folder in out/.

Each STL in a folder (board segments, tile plates) is put on its own PrusaSlicer bed
(PrusaSlicer >= 2.9 multiple beds). Every bed whose part has raised print / Braille above
the body gets an M600 colour change (white body -> black lettering). The printer, print and
filament profiles are taken from the local PrusaSlicer installation and embedded.

Usage:  python make_3mf.py [poem ...]          (default: every folder in out/)
"""
import math, os, re, struct, subprocess, sys, tempfile, zipfile
from concurrent.futures import ProcessPoolExecutor
from datetime import datetime, timezone

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "out")

PRUSA = r"C:\Program Files\Prusa3D\PrusaSlicer\prusa-slicer-console.exe"
PRINTER = "Original Prusa i3 MK3S & MK3S+"
FILAMENT = "Prusament PLA"
# layer height -> print profile, snapshot of the printer, print and filament profile
PROFILES = {0.15: ("0.15mm QUALITY @MK3", os.path.join(ROOT, "prusa_profile.ini")),
            0.2: ("0.20mm QUALITY @MK3", os.path.join(ROOT, "prusa_profile_020.ini"))}
MAX_BEDS = 9            # PrusaSlicer shows at most 9 beds per project
BODY_TOP = 4.1         # tile_h = floor_h + wall_h in lib/poesie.scad
SNAP_SETS = ("universal", "universal_mini", "universal_mini_fit")
BODY_TOPS = {n: 5.15 for n in SNAP_SETS}   # sets that override tile_h
FIRST_LAYER, LAYER = 0.2, 0.15
LAYERS = {n: 0.2 for n in SNAP_SETS}       # sets with another layer height: the snap fit was tried out with 0.2
ONE_COLOUR = {"universal_mini_fit"}    # sets printed without a colour change
BODY_COLOUR, TEXT_COLOUR = "#FFFFFF", "#000000"


def layer_of(name):
    return LAYERS.get(name, LAYER)


# ------------------------------------------------------------------ config

def load_config(layer):
    # With PrusaSlicer installed, read the profiles from it and refresh the snapshot;
    # without it (e.g. in CI), use that snapshot.
    print_profile, snapshot = PROFILES[layer]
    if os.path.exists(PRUSA):
        ini = os.path.join(tempfile.mkdtemp(), "config.ini")
        subprocess.run([PRUSA, "--datadir", os.path.join(os.environ["APPDATA"], "PrusaSlicer"),
                        "--printer-profile", PRINTER, "--print-profile", print_profile, "--material-profile", FILAMENT,
                        "--save", ini], check=True, capture_output=True)
        lines = [l for l in open(ini, encoding="utf-8") if " = " in l and not l.startswith("#")]
        open(snapshot, "w", encoding="utf-8", newline="\n").writelines(lines)
    cfg = {}
    for line in open(snapshot, encoding="utf-8"):
        if " = " in line and not line.startswith("#"):
            k, v = line.rstrip("\n").split(" = ", 1)
            cfg[k] = v
    cfg["filament_colour"] = BODY_COLOUR
    return cfg


def bed_size(cfg):
    pts = [tuple(map(float, p.split("x"))) for p in cfg["bed_shape"].split(",")]
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


# ------------------------------------------------------------------ multiple beds (PrusaSlicer MultipleBeds.cpp)

def grid_coords(i):
    if i == 0:
        return 0, 0
    id_ = i + 1
    a = 1
    while (a + 1) * (a + 1) < id_:
        a += 1
    id_ -= a * a
    return (a, id_ - 1) if id_ <= a else (id_ - a - 1, a)


def bed_translation(i, w, h):
    gap = min(100.0, math.hypot(w, h) * 0.3)
    x, y = grid_coords(i)
    return x * (w + gap), y * (h + gap)


# ------------------------------------------------------------------ mesh

def read_stl(path):
    data = open(path, "rb").read()
    n = struct.unpack("<I", data[80:84])[0]
    index, tris = {}, []
    for t in range(n):
        o = 84 + 50 * t + 12
        # identical vertices are bit-identical in OpenSCAD's output, so the raw bytes are the key
        tri = [index.setdefault(data[o + 12 * j: o + 12 * j + 12], len(index)) for j in range(3)]
        if tri[0] != tri[1] and tri[1] != tri[2] and tri[0] != tri[2]:
            tris.append(tri)
    verts = [struct.unpack("<3f", k) for k in index]   # dicts keep insertion order
    return verts, tris


def model_xml(objects):
    out = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<model unit="millimeter" xml:lang="en-US" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02" '
           'xmlns:slic3rpe="http://schemas.slic3r.org/3mf/2017/06">',
           ' <metadata name="slic3rpe:Version3mf">1</metadata>',
           ' <metadata name="Application">PrusaSlicer-2.9.7</metadata>',
           f' <metadata name="CreationDate">{datetime.now(timezone.utc):%Y-%m-%d}</metadata>',
           ' <resources>']
    build = []
    for oid, (name, verts, tris, places) in enumerate(objects, 1):
        out.append(f'  <object id="{oid}" name="{name}" type="model">')
        out.append('   <mesh>\n    <vertices>')
        out += [f'     <vertex x="{v[0]:.5f}" y="{v[1]:.5f}" z="{v[2]:.5f}"/>' for v in verts]
        out.append('    </vertices>\n    <triangles>')
        out += [f'     <triangle v1="{a}" v2="{b}" v3="{c}"/>' for a, b, c in tris]
        out.append('    </triangles>\n   </mesh>\n  </object>')
        build += [f'  <item objectid="{oid}" transform="1 0 0 0 1 0 0 0 1 {tx:.5f} {ty:.5f} {tz:.5f}" printable="1"/>'
                  for tx, ty, tz in places]
    out += [' </resources>', ' <build>'] + build + [' </build>', '</model>']
    return "\n".join(out)


CONTENT_TYPES = """<?xml version="1.0" encoding="UTF-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
 <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
 <Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>
</Types>"""

RELS = """<?xml version="1.0" encoding="UTF-8"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
 <Relationship Target="/3D/3dmodel.model" Id="rel-1" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/>
</Relationships>"""


def colour_change_z(body_top, layer):
    # first layer that lies completely above the body
    z = FIRST_LAYER
    while z < body_top - 1e-6:
        z += layer
    return round(z + layer, 4)


def custom_gcode_xml(beds_with_change, cfg, body_top, layer):
    gcode = cfg.get("color_change_gcode", "M600")
    blocks = []
    for bed in sorted(set([0]) | set(beds_with_change)):   # bed 0 is always written
        codes = ""
        if bed in beds_with_change:
            codes = (f'<code print_z="{colour_change_z(body_top, layer)}" type="0" extruder="1" color="{TEXT_COLOUR}" '
                     f'extra="" gcode="{gcode}"/>\n')
        blocks.append(f'<custom_gcodes_per_print_z bed_idx="{bed}">\n{codes}<mode value="SingleExtruder"/>\n'
                      f'</custom_gcodes_per_print_z>')
    return '<?xml version="1.0" encoding="utf-8"?>\n' + "\n".join(blocks) + "\n"


def sort_key(f):
    # boards first, then tile plates; numbers compared as numbers (tiles_2 before tiles_10)
    return (0 if f.startswith("board") else 1, [int(p) if p.isdigit() else p for p in re.split(r"(\d+)", f)])


def make_project(folder, cfg):
    stls = sorted((f for f in os.listdir(folder) if f.endswith(".stl")
                   and not f.endswith(("_body.stl", "_raised.stl"))), key=sort_key)
    if not stls:
        return None
    # optional copies.txt: "<file.stl> <n>" puts a part on n beds (e.g. the universal board module)
    copies = {}
    if os.path.exists(os.path.join(folder, "copies.txt")):
        for line in open(os.path.join(folder, "copies.txt"), encoding="utf-8"):
            if line.split():
                copies[line.split()[0]] = int(line.split()[1])
    body_top = BODY_TOPS.get(os.path.basename(folder), BODY_TOP)
    layer = layer_of(os.path.basename(folder))
    x0, y0, x1, y1 = bed_size(cfg)
    w, h = x1 - x0, y1 - y0
    meshes = {}
    for f in stls:
        verts, tris = read_stl(os.path.join(folder, f))
        xs, ys, zs = zip(*verts)
        cx, cy, z0 = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, min(zs)
        verts = [(x - cx, y - cy, z - z0) for x, y, z in verts]     # centre the object on its origin
        meshes[f] = (verts, tris, max(zs) - z0 > body_top + 0.05 and os.path.basename(folder) not in ONE_COLOUR)
    beds = [f for f in stls for _ in range(copies.get(f, 1))]

    # PrusaSlicer shows at most MAX_BEDS beds: split larger sets into <name>_1.3mf, <name>_2.3mf, ...
    name = os.path.basename(folder)
    for old in os.listdir(folder):
        if old.endswith(".3mf"):
            os.remove(os.path.join(folder, old))
    groups = [beds[i:i + MAX_BEDS] for i in range(0, len(beds), MAX_BEDS)]
    result = []
    for g, group in enumerate(groups, 1):
        objects, changes = [], []
        for f in dict.fromkeys(group):                     # each part once, in bed order
            places = []
            for bed, b in enumerate(group):
                if b == f:
                    bx, by = bed_translation(bed, w, h)
                    places.append((bx + x0 + w / 2, by + y0 + h / 2, 0))
                    if meshes[f][2]:
                        changes.append(bed)
            objects.append((f[:-4], meshes[f][0], meshes[f][1], places))
        changes.sort()
        file = name + (f"_{g}" if len(groups) > 1 else "") + ".3mf"
        with zipfile.ZipFile(os.path.join(folder, file), "w", zipfile.ZIP_DEFLATED) as z:
            z.writestr("[Content_Types].xml", CONTENT_TYPES)
            z.writestr("_rels/.rels", RELS)
            z.writestr("3D/3dmodel.model", model_xml(objects))
            z.writestr("Metadata/Slic3r_PE.config",
                       "; generated by PrusaSlicer 2.9.7\n" + "".join(f"; {k} = {v}\n" for k, v in cfg.items()))
            z.writestr("Metadata/Prusa_Slicer_custom_gcode_per_print_z.xml", custom_gcode_xml(changes, cfg, body_top, layer))
        result.append((file, len(group), changes))
    return result


def main():
    names = sys.argv[1:] or sorted(d for d in os.listdir(OUT) if os.path.isdir(os.path.join(OUT, d)))
    cfgs = {l: load_config(l) for l in sorted({layer_of(n) for n in names})}
    with ProcessPoolExecutor() as pool:
        for res in pool.map(make_project, [os.path.join(OUT, n) for n in names], [cfgs[layer_of(n)] for n in names]):
            for file, n, changes in res or []:
                print(f"{file:36s} {n} bed(s), colour change on bed(s) {changes}", flush=True)


if __name__ == "__main__":
    main()
