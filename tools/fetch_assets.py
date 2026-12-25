#!/usr/bin/env python3
"""Downloads free CC0 assets from Poly Haven (polyhaven.com) into assets/ph/.
Runs in CI before the Godot import. Never fails the build: missing assets fall back to procedural ones."""
import json, os, sys, urllib.request

API = "https://api.polyhaven.com"
UA = {"User-Agent": "zhs-game-build/0.1 (github.com/netparadis/zhs-game)"}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ph")

TEX = {
    "ground": ["cobblestone_floor_08", "cobblestone_05", "cobblestone_floor_04"],
    "wall_a": ["yellow_plaster_02", "beige_wall_002"],
    "wall_b": ["red_plaster_weathered", "worn_mossy_plasterwall"],
    "wall_c": ["beige_wall_001", "white_stucco_02"],
    "wall_d": ["blue_plaster_weathered", "painted_brick"],
    "wall_e": ["worn_plaster_wall", "plastered_wall_02"],
    "brick": ["castle_brick_02_red", "brick_wall_001"],
    "stone": ["plaster_stone_wall_01", "castle_brick_07"],
    "roof": ["clay_roof_tiles_02", "clay_roof_tiles", "roof_tiles_14"],
    "metal": ["corrugated_iron"],
    "wood": ["weathered_brown_planks", "brown_planks_03", "wood_planks", "old_planks_02", "weathered_planks", "@wood:brown", "@wood:plank"],
}
HDRI = {"sky": ("belfast_sunset_puresky", "2k")}
MODELS = ["Barrel_01", "Lantern_01", "WoodenTable_01", "WoodenChair_01", "CoffeeCart_01", "CheeseBox_01"]


def get(url, binary=False):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=120) as r:
        d = r.read()
    return d if binary else json.loads(d)


def save(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if os.path.exists(path) and os.path.getsize(path) > 0:
        return
    with open(path, "wb") as f:
        f.write(get(url, True))
    print("  saved", os.path.relpath(path, OUT), os.path.getsize(path) // 1024, "KB")


def pick(d, *names):
    low = {k.lower(): v for k, v in d.items()}
    for n in names:
        if n.lower() in low:
            return low[n.lower()]
    return None


def resolve(cands):
    for c in cands:
        try:
            if c.startswith("@"):
                cat, kw = c[1:].split(":")
                ids = sorted(get(f"{API}/assets?t=textures&c={cat}").keys())
                ids = [i for i in ids if kw in i]
                if not ids:
                    continue
                c = ids[0]
            files = get(f"{API}/files/{c}")
            if pick(files, "Diffuse", "diff", "col"):
                return c, files
        except Exception as e:
            print("  !", c, e)
    return None, None


def tex(slot, cands):
    aid, files = resolve(cands)
    if not aid:
        print("texture slot", slot, "-> none found")
        return
    print("texture slot", slot, "->", aid)
    for suffix, names in (("diff", ("Diffuse", "diff", "col")), ("nor", ("nor_gl",)), ("rough", ("Rough", "rough"))):
        m = pick(files, *names)
        try:
            save(m["1k"]["jpg"]["url"], os.path.join(OUT, "tex", f"{slot}_{suffix}.jpg"))
        except Exception as e:
            print("  ! no", suffix, "for", aid, e)


def hdri(slot, aid, res):
    try:
        files = get(f"{API}/files/{aid}")
        save(files["hdri"][res]["hdr"]["url"], os.path.join(OUT, "hdri", f"{slot}.hdr"))
        print("hdri", slot, "->", aid)
    except Exception as e:
        print("  ! hdri", aid, e)


def model(aid):
    try:
        files = get(f"{API}/files/{aid}")
        g = files["gltf"]["1k"]["gltf"]
        base = os.path.join(OUT, "models", aid)
        save(g["url"], os.path.join(base, aid + ".gltf"))
        for rel, inf in g.get("include", {}).items():
            save(inf["url"], os.path.join(base, rel))
        print("model ->", aid)
    except Exception as e:
        print("  ! model", aid, e)


if __name__ == "__main__":
    for s, c in TEX.items():
        tex(s, c)
    for s, (a, r) in HDRI.items():
        hdri(s, a, r)
    for m in MODELS:
        model(m)
    print("done")
