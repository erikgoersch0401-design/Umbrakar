#!/usr/bin/env python3
"""Renders 27 crisp 128x128 3D studio icons for all wearable NPC clothing GLBs (Etappe 4).

Reads actual triangle geometry & PBR base colors from assets/models/npc_clothing/*.glb,
renders each item from an optimal 3/4 showcase angle with studio key/fill/rim lighting
on an Umbrakar-Blue studio gradient (#0B2545 -> #1B4670), and saves 2x supersampled
PNG icons to assets/icons/items_clothing/<item_id>.png.
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path
from PIL import Image, ImageDraw

REPO_ROOT = Path(__file__).resolve().parent.parent
CLOTH_DIR = REPO_ROOT / "assets" / "models" / "npc_clothing"
OUT_DIR = REPO_ROOT / "assets" / "icons" / "items_clothing"

# All 27 wearable NPC clothing items: item_id -> (glb_filename, yaw_deg, pitch_deg)
CLOTHING_ITEMS = {
    # 9 Headpieces
    "kleidung_barett_buergermeister": ("barett_buergermeister.glb", 26.0, 22.0),
    "kleidung_hut_stroh": ("hut_stroh.glb", 24.0, 22.0),
    "kleidung_kappe_haendler": ("kappe_haendler.glb", 32.0, 18.0),
    "kleidung_kappe_laterne": ("kappe_laterne.glb", 32.0, 18.0),
    "kleidung_kappe_metzger": ("kappe_metzger.glb", 32.0, 18.0),
    "kleidung_kappe_baumeister": ("kappe_baumeister.glb", 32.0, 18.0),
    "kleidung_kopftuch_baeuerin": ("kopftuch_baeuerin.glb", 24.0, 14.0),
    "kleidung_hut_spitz_zauberer": ("hut_spitz_zauberer.glb", 22.0, 14.0),
    "kleidung_hut_spitz_hexe": ("hut_spitz_hexe.glb", 22.0, 14.0),
    "kleidung_helm_wache": ("helm_wache.glb", 24.0, 16.0),
    # 12 Torso garments
    "kleidung_mantel_festlich": ("teil_mantel_festlich.glb", 20.0, 10.0),
    "kleidung_hemd_bauer": ("teil_hemd_bauer.glb", 20.0, 10.0),
    "kleidung_bluse_schuerze": ("teil_bluse_schuerze_baeuerin.glb", 20.0, 10.0),
    "kleidung_lederschuerze_schmied": ("teil_lederschuerze_schmied.glb", 18.0, 10.0),
    "kleidung_schuerze_metzger": ("teil_schuerze_hell_metzger.glb", 18.0, 10.0),
    "kleidung_weste_haendler": ("teil_weste_haendler.glb", 20.0, 10.0),
    "kleidung_zunftweste_baumeister": ("teil_zunftweste_baumeister.glb", 20.0, 10.0),
    "kleidung_jacke_laterne": ("teil_jacke_laterne.glb", 20.0, 10.0),
    "kleidung_gewand_zauberer": ("teil_gewand_lang.glb", 20.0, 10.0),
    "kleidung_kleid_hexe": ("teil_kleid_hexe.glb", 20.0, 10.0),
    "kleidung_kutte_prediger": ("teil_kutte_prediger.glb", 20.0, 10.0),
    "kleidung_brustpanzer_wache": ("teil_brustpanzer_wache.glb", 20.0, 12.0),
    # 1 Cloak
    "kleidung_umhang_kurz": ("umhang_kurz.glb", 26.0, 12.0),
    # 6 Accessories
    "kleidung_amtskette_gold": ("amtskette_gold.glb", 14.0, 12.0),
    "kleidung_guertel_taschen": ("guertel_taschen.glb", 24.0, 22.0),
    "kleidung_kordelguertel": ("kordelguertel.glb", 22.0, 28.0),
    "kleidung_kraeutertasche": ("kraeutertasche.glb", 28.0, 14.0),
    "kleidung_glaubenssymbol_buch": ("glaubenssymbol_buch.glb", 28.0, 16.0),
    "kleidung_schluesselbund_oelkanne": ("schluesselbund_oelkanne.glb", 22.0, 16.0),
}


def mat4_mul(a, b):
    res = [0.0] * 16
    for c in range(4):
        for r in range(4):
            res[c * 4 + r] = sum(a[k * 4 + r] * b[c * 4 + k] for k in range(4))
    return res


def node_mat(n):
    if "matrix" in n:
        return n["matrix"]
    t = n.get("translation", [0.0, 0.0, 0.0])
    q = n.get("rotation", [0.0, 0.0, 0.0, 1.0])
    s = n.get("scale", [1.0, 1.0, 1.0])
    x, y, z, w = q
    xx, yy, zz = x * x, y * y, z * z
    xy, xz, yz = x * y, x * z, y * z
    wx, wy, wz = w * x, w * y, w * z
    return [
        (1 - 2 * (yy + zz)) * s[0], (2 * (xy + wz)) * s[0], (2 * (xz - wy)) * s[0], 0.0,
        (2 * (xy - wz)) * s[1], (1 - 2 * (xx + zz)) * s[1], (2 * (yz + wx)) * s[1], 0.0,
        (2 * (xz + wy)) * s[2], (2 * (yz - wx)) * s[2], (1 - 2 * (xx + yy)) * s[2], 0.0,
        t[0], t[1], t[2], 1.0,
    ]


def xform_pt(m, p):
    return (
        m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12],
        m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13],
        m[2] * p[0] + m[6] * p[1] + m[10] * p[2] + m[14],
    )


def load_glb_triangles(glb_path: Path):
    data = glb_path.read_bytes()
    c0_len, _ = struct.unpack("<II", data[12:20])
    gltf = json.loads(data[20 : 20 + c0_len])
    bin_off = 20 + c0_len
    c1_len, _ = struct.unpack("<II", data[bin_off : bin_off + 8])
    blob = data[bin_off + 8 : bin_off + 8 + c1_len]

    def read_acc(acc_idx: int):
        acc = gltf["accessors"][acc_idx]
        bv = gltf["bufferViews"][acc["bufferView"]]
        offset = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        count = acc["count"]
        comp = acc["componentType"]
        ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
        fmt_ch = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}[comp]
        s_obj = struct.Struct("<" + fmt_ch * ncomp)
        stride = bv.get("byteStride", s_obj.size)
        out = []
        for i in range(count):
            v = s_obj.unpack_from(blob, offset + i * stride)
            out.append(v[0] if ncomp == 1 else v)
        return out

    nodes = gltf.get("nodes", [])
    parents = {}
    for i, n in enumerate(nodes):
        for ch in n.get("children", []):
            parents[ch] = i
    world_mats = {}

    def get_wm(i):
        if i in world_mats:
            return world_mats[i]
        lm = node_mat(nodes[i])
        wm = mat4_mul(get_wm(parents[i]), lm) if i in parents else lm
        world_mats[i] = wm
        return wm

    mats = gltf.get("materials", [])
    tris = []
    for ni, n in enumerate(nodes):
        if "mesh" not in n:
            continue
        wm = get_wm(ni)
        mesh = gltf["meshes"][n["mesh"]]
        for prim in mesh.get("primitives", []):
            pos_idx = prim["attributes"].get("POSITION")
            if pos_idx is None:
                continue
            pts = [xform_pt(wm, p) for p in read_acc(pos_idx)]
            if "indices" in prim:
                idxs = read_acc(prim["indices"])
            else:
                idxs = list(range(len(pts)))
            mat_d = mats[prim["material"]] if "material" in prim and prim["material"] < len(mats) else {}
            pbr = mat_d.get("pbrMetallicRoughness", {})
            bc = pbr.get("baseColorFactor", [0.68, 0.72, 0.78, 1.0])
            met = float(pbr.get("metallicFactor", 0.0))
            rough = float(pbr.get("roughnessFactor", 0.75))
            # Convert linear GLTF baseColorFactor -> sRGB-like vibrant display color
            rgb = (
                min(1.0, max(0.0, bc[0]) ** (1.0 / 2.2)),
                min(1.0, max(0.0, bc[1]) ** (1.0 / 2.2)),
                min(1.0, max(0.0, bc[2]) ** (1.0 / 2.2)),
            )
            for ti in range(0, len(idxs), 3):
                p0, p1, p2 = pts[idxs[ti]], pts[idxs[ti + 1]], pts[idxs[ti + 2]]
                tris.append((p0, p1, p2, rgb, met, rough))
    return tris


def make_studio_bg(size: int) -> Image.Image:
    """Umbrakar-Blue studio gradient backdrop (#0B2545 edge -> #1D4D7E center glow)."""
    img = Image.new("RGBA", (size, size), (11, 37, 69, 255))
    px = img.load()
    cx = size * 0.5
    cy = size * 0.48
    max_r = size * 0.68
    for y in range(size):
        dy = y - cy
        for x in range(size):
            dx = x - cx
            t = min(1.0, math.hypot(dx, dy) / max_r)
            s = (1.0 - t) ** 1.35
            r = int(12 + 26 * s)
            g = int(38 + 56 * s)
            b = int(70 + 86 * s)
            px[x, y] = (r, g, b, 255)
    # Subtle Umbrakar blue border inside icon
    draw = ImageDraw.Draw(img)
    draw.rectangle([2, 2, size - 3, size - 3], outline=(46, 134, 222, 165), width=2)
    return img


def render_glb_icon(glb_path: Path, yaw_deg: float, pitch_deg: float, out_path: Path) -> None:
    tris = load_glb_triangles(glb_path)
    ss = 256
    bg = make_studio_bg(ss)
    if not tris:
        bg.resize((128, 128), Image.Resampling.LANCZOS).save(out_path)
        return

    # Rotate triangles by yaw (around Y) then pitch (around X)
    ry = math.radians(yaw_deg)
    rx = math.radians(pitch_deg)
    cy, sy = math.cos(ry), math.sin(ry)
    cx, sx = math.cos(rx), math.sin(rx)

    def rot_pt(p):
        x1 = p[0] * cy + p[2] * sy
        y1 = p[1]
        z1 = -p[0] * sy + p[2] * cy
        x2 = x1
        y2 = y1 * cx - z1 * sx
        z2 = y1 * sx + z1 * cx
        return (x2, y2, z2)

    r_tris = []
    min_x = min_y = 1e9
    max_x = max_y = -1e9
    for p0, p1, p2, rgb, met, rough in tris:
        q0, q1, q2 = rot_pt(p0), rot_pt(p1), rot_pt(p2)
        for q in (q0, q1, q2):
            if q[0] < min_x: min_x = q[0]
            if q[0] > max_x: max_x = q[0]
            if q[1] < min_y: min_y = q[1]
            if q[1] > max_y: max_y = q[1]
        # Face normal
        ux, uy, uz = q1[0] - q0[0], q1[1] - q0[1], q1[2] - q0[2]
        vx, vy, vz = q2[0] - q0[0], q2[1] - q0[1], q2[2] - q0[2]
        nx = uy * vz - uz * vy
        ny = uz * vx - ux * vz
        nz = ux * vy - uy * vx
        nl = math.sqrt(nx * nx + ny * ny + nz * nz)
        if nl < 1e-9:
            continue
        nx, ny, nz = nx / nl, ny / nl, nz / nl
        # Two-sided shading (garment shells are thin open surfaces)
        if nz < 0.0:
            nx, ny, nz = -nx, -ny, -nz
        # Studio 3-point lighting: warm key + cool Umbrakar fill + bright rim
        lx, ly, lz = 0.42, 0.62, 0.66
        ndotl = max(0.0, nx * lx + ny * ly + nz * lz)
        fill = max(0.0, nx * (-0.55) + ny * 0.25 + nz * 0.40) * 0.32
        rim = ((1.0 - max(0.0, nz)) ** 2.2) * (0.28 + 0.30 * met)
        # Half-vector specular for metallic/polished pieces (helm, amtskette, brustpanzer)
        hx, hy, hz = 0.22, 0.34, 0.91
        hl = math.sqrt(hx * hx + hy * hy + hz * hz)
        ndoth = max(0.0, (nx * hx + ny * hy + nz * hz) / hl)
        spec_pow = 8.0 + (1.0 - rough) * 32.0
        spec = (ndoth ** spec_pow) * (0.14 + 0.52 * met + 0.22 * (1.0 - rough))

        amb = 0.34
        lit_r = rgb[0] * (amb + 0.72 * ndotl + fill * 0.78) + spec * (0.65 + 0.35 * rgb[0]) + rim * 0.28
        lit_g = rgb[1] * (amb + 0.72 * ndotl + fill * 0.92) + spec * (0.72 + 0.28 * rgb[1]) + rim * 0.45
        lit_b = rgb[2] * (amb + 0.72 * ndotl + fill * 1.15) + spec * (0.80 + 0.20 * rgb[2]) + rim * 0.65
        col = (
            int(min(1.0, max(0.0, lit_r)) * 255),
            int(min(1.0, max(0.0, lit_g)) * 255),
            int(min(1.0, max(0.0, lit_b)) * 255),
            255,
        )
        z_avg = (q0[2] + q1[2] + q2[2]) / 3.0
        r_tris.append((z_avg, q0, q1, q2, col))

    span = max(max_x - min_x, max_y - min_y, 0.02)
    scale = (ss * 0.76) / span
    cx = (min_x + max_x) * 0.5
    cy = (min_y + max_y) * 0.5

    # Painter's algorithm (back-to-front by Z)
    r_tris.sort(key=lambda t: t[0])

    # Render silhouette shadow first for crisp depth pop
    shadow_layer = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    s_draw = ImageDraw.Draw(shadow_layer)
    fg_layer = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    f_draw = ImageDraw.Draw(fg_layer)

    for _, q0, q1, q2, col in r_tris:
        pts2 = [
            (ss * 0.5 + (q[0] - cx) * scale, ss * 0.52 - (q[1] - cy) * scale)
            for q in (q0, q1, q2)
        ]
        s_pts = [(x + 4, y + 6) for (x, y) in pts2]
        s_draw.polygon(s_pts, fill=(4, 12, 24, 95))
        f_draw.polygon(pts2, fill=col)

    comp = Image.alpha_composite(bg, shadow_layer)
    comp = Image.alpha_composite(comp, fg_layer)
    final = comp.resize((128, 128), Image.Resampling.LANCZOS)
    final.save(out_path, format="PNG", optimize=True)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for item_id, (glb_name, yaw, pitch) in CLOTHING_ITEMS.items():
        glb_path = CLOTH_DIR / glb_name
        if not glb_path.exists():
            raise FileNotFoundError(f"Missing clothing GLB: {glb_path}")
        out_path = OUT_DIR / f"{item_id}.png"
        render_glb_icon(glb_path, yaw, pitch, out_path)
        print(f"  [ICON] {out_path.relative_to(REPO_ROOT)} ({out_path.stat().st_size} B)")
    print(f"[ICONS] Rendered {len(CLOTHING_ITEMS)} clothing icons.")


if __name__ == "__main__":
    main()
