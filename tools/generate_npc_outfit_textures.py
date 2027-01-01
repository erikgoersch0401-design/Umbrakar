#!/usr/bin/env python3
"""Generates UV-exact, PBR-fold-preserving tailored profession body textures for Umbrakar: Hollow (Etappe 4).

Reads the exact vertex positions, UVs, and skinning joint weights from
assets/models/npcs/dorfbewohner_meshy_rig.glb (male) and
assets/models/npcs/dorfbewohnerin_meshy_rig.glb (female) WITHOUT modifying the
standard body proportions, skeleton, or animations.

Outputs:
  - 16 distinct profession/gender NPC body albedo textures:
      assets/textures/npc_outfits/body_<outfit_id>.jpg
    with tailored coats, steel cuirass, leather/linen aprons, buttoned vests,
    Two-Arches temple stoles, arcane robes, witch corsets, oilskin jackets,
    matching sleeves/trousers/boots, and authentic bearded vs. clean-shaven faces.
  - 11 player torso-clothing body textures (preserving the player's own face/hair):
      assets/textures/npc_outfits/player_torso_<item_id>.jpg
    so wearable NPC torso garments deform 100% smoothly with the player's skeleton
    without rigid-shell clipping or zig-zag triangle seams.
"""

from __future__ import annotations

import io
import json
import math
import struct
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

REPO_ROOT = Path(__file__).resolve().parent.parent
MALE_GLB = REPO_ROOT / "assets" / "models" / "npcs" / "dorfbewohner_meshy_rig.glb"
FEMALE_GLB = REPO_ROOT / "assets" / "models" / "npcs" / "dorfbewohnerin_meshy_rig.glb"
OUT_DIR = REPO_ROOT / "assets" / "textures" / "npc_outfits"

HEAD_JOINTS = {4, 5}
TORSO_ARM_JOINTS = {1, 2, 3, 6, 7, 8, 25, 26, 27}
HAND_JOINTS = set(range(9, 25)) | set(range(28, 44))
HIP_LEG_JOINTS = {0, 44, 45, 48, 49}
FOOT_JOINTS = {46, 47, 50, 51}


def hex_rgb(h: str) -> tuple[float, float, float]:
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0)


def clamp01(x: float) -> float:
    return 0.0 if x < 0.0 else (1.0 if x > 1.0 else x)


def load_glb_mesh_and_albedo(glb_path: Path):
    data = glb_path.read_bytes()
    c0_len, _ = struct.unpack("<II", data[12:20])
    gltf = json.loads(data[20 : 20 + c0_len])
    bin_off = 20 + c0_len
    c1_len, _ = struct.unpack("<II", data[bin_off : bin_off + 8])
    blob = data[bin_off + 8 : bin_off + 8 + c1_len]

    albedo_img = None
    for idx, img in enumerate(gltf.get("images", [])):
        if img.get("name") == "Image_0" or idx == 1:
            bv = gltf["bufferViews"][img["bufferView"]]
            raw = blob[bv.get("byteOffset", 0) : bv.get("byteOffset", 0) + bv["byteLength"]]
            albedo_img = Image.open(io.BytesIO(raw)).convert("RGB")
            if img.get("name") == "Image_0":
                break
    if albedo_img is None:
        raise RuntimeError(f"Missing Image_0 in {glb_path}")

    def read_accessor(acc_idx: int):
        acc = gltf["accessors"][acc_idx]
        bv = gltf["bufferViews"][acc["bufferView"]]
        offset = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        count = acc["count"]
        comp = acc["componentType"]
        atype = acc["type"]
        ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[atype]
        fmt_ch = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}[comp]
        item_sz = struct.calcsize("<" + fmt_ch * ncomp)
        stride = bv.get("byteStride", item_sz)
        out = []
        s_obj = struct.Struct("<" + fmt_ch * ncomp)
        for i in range(count):
            v = s_obj.unpack_from(blob, offset + i * stride)
            out.append(v[0] if ncomp == 1 else v)
        return out

    mesh = next(m for m in gltf["meshes"] if m.get("name") == "Mesh_0")
    prim = mesh["primitives"][0]
    positions = read_accessor(prim["attributes"]["POSITION"])
    uvs = read_accessor(prim["attributes"]["TEXCOORD_0"])
    joints = read_accessor(prim["attributes"]["JOINTS_0"])
    weights = read_accessor(prim["attributes"]["WEIGHTS_0"])
    indices = read_accessor(prim["indices"])
    return albedo_img, positions, uvs, joints, weights, indices


def build_uv_region_maps(glb_path: Path):
    """Rasterizes semantic body masks AND smooth 3D position maps (x, t_h, z) into UV space."""
    albedo_img, positions, uvs, joints, weights, indices = load_glb_mesh_and_albedo(glb_path)
    w, h = albedo_img.size

    ys = [p[1] for p in positions]
    min_y, max_y = min(ys), max(ys)
    height = max(0.01, max_y - min_y)

    dom_joint = []
    for j4, w4 in zip(joints, weights):
        best_i = 0
        if w4[1] > w4[best_i]:
            best_i = 1
        if w4[2] > w4[best_i]:
            best_i = 2
        if w4[3] > w4[best_i]:
            best_i = 3
        dom_joint.append(j4[best_i])

    mask_img = Image.new("L", (w, h), 0)
    draw_m = ImageDraw.Draw(mask_img)

    # Exact per-pixel barycentric 3D coordinate map (eliminates all triangle zig-zag seams!)
    pos_r = [128] * (w * h)
    pos_g = [128] * (w * h)
    pos_b = [128] * (w * h)
    pos_cov = bytearray(w * h)

    tris_by_priority = {1: [], 2: [], 3: [], 4: [], 5: [], 6: [], 7: []}

    for ti in range(0, len(indices), 3):
        i0, i1, i2 = indices[ti], indices[ti + 1], indices[ti + 2]
        p0, p1, p2 = positions[i0], positions[i1], positions[i2]
        cx = (p0[0] + p1[0] + p2[0]) / 3.0
        cy = (p0[1] + p1[1] + p2[1]) / 3.0
        cz = (p0[2] + p1[2] + p2[2]) / 3.0
        t_h = (cy - min_y) / height

        js = (dom_joint[i0], dom_joint[i1], dom_joint[i2])
        n_hand = sum(1 for j in js if j in HAND_JOINTS)
        n_head = sum(1 for j in js if j in HEAD_JOINTS)
        n_foot = sum(1 for j in js if j in FOOT_JOINTS)
        n_torso = sum(1 for j in js if j in TORSO_ARM_JOINTS)
        n_leg = sum(1 for j in js if j in HIP_LEG_JOINTS)

        reg = 1
        if n_hand >= 2 or (abs(cx) > 0.69 and t_h > 0.65):
            reg = 4
        elif n_head >= 2 or t_h >= 0.845:
            if t_h < 0.858:
                reg = 4
            elif 0.858 <= t_h <= 0.910 and cz > -0.025:
                reg = 6
            else:
                reg = 5
        elif n_foot >= 2 or t_h < 0.165:
            reg = 3
        elif n_torso >= 2 or (t_h >= 0.56 and abs(cx) <= 0.69):
            if (0.61 <= abs(cx) <= 0.69 and t_h > 0.68) or (0.815 <= t_h <= 0.845 and abs(cx) < 0.14):
                reg = 7
            else:
                reg = 1
        elif n_leg >= 2 or t_h < 0.56:
            reg = 2
        else:
            reg = 1

        uv0, uv1, uv2 = uvs[i0], uvs[i1], uvs[i2]
        x0, y0 = uv0[0] * w, uv0[1] * h
        x1, y1 = uv1[0] * w, uv1[1] * h
        x2, y2 = uv2[0] * w, uv2[1] * h
        poly = [(x0, y0), (x1, y1), (x2, y2)]
        c0 = (clamp01((p0[0] + 0.80) / 1.60) * 255.0, clamp01((p0[1] - min_y) / height) * 255.0, clamp01((p0[2] + 0.40) / 0.80) * 255.0)
        c1 = (clamp01((p1[0] + 0.80) / 1.60) * 255.0, clamp01((p1[1] - min_y) / height) * 255.0, clamp01((p1[2] + 0.40) / 0.80) * 255.0)
        c2 = (clamp01((p2[0] + 0.80) / 1.60) * 255.0, clamp01((p2[1] - min_y) / height) * 255.0, clamp01((p2[2] + 0.40) / 0.80) * 255.0)
        tris_by_priority[reg].append((poly, c0, c1, c2))

    for reg in (2, 3, 1, 7, 4, 5, 6):
        for poly, c0, c1, c2 in tris_by_priority[reg]:
            draw_m.polygon(poly, fill=reg)
            (x0, y0), (x1, y1), (x2, y2) = poly
            denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
            if abs(denom) < 1e-6:
                continue
            inv_d = 1.0 / denom
            min_px = max(0, int(math.floor(min(x0, x1, x2))))
            max_px = min(w - 1, int(math.ceil(max(x0, x1, x2))))
            min_py = max(0, int(math.floor(min(y0, y1, y2))))
            max_py = min(h - 1, int(math.ceil(max(y0, y1, y2))))
            r0, g0, b0 = c0
            r1, g1, b1 = c1
            r2, g2, b2 = c2
            dy12 = y1 - y2
            dx21 = x2 - x1
            dy20 = y2 - y0
            dx02 = x0 - x2
            for py in range(min_py, max_py + 1):
                fy = py + 0.5
                row_off = py * w
                w0_y = dx21 * (fy - y2)
                w1_y = dx02 * (fy - y2)
                for px in range(min_px, max_px + 1):
                    fx = px + 0.5
                    l0 = (dy12 * (fx - x2) + w0_y) * inv_d
                    if l0 < -0.02:
                        continue
                    l1 = (dy20 * (fx - x2) + w1_y) * inv_d
                    if l1 < -0.02:
                        continue
                    l2 = 1.0 - l0 - l1
                    if l2 < -0.02:
                        continue
                    l0c = 0.0 if l0 < 0.0 else (1.0 if l0 > 1.0 else l0)
                    l1c = 0.0 if l1 < 0.0 else (1.0 if l1 > 1.0 else l1)
                    l2c = max(0.0, 1.0 - l0c - l1c)
                    idx = row_off + px
                    pos_r[idx] = int(r0 * l0c + r1 * l1c + r2 * l2c)
                    pos_g[idx] = int(g0 * l0c + g1 * l1c + g2 * l2c)
                    pos_b[idx] = int(b0 * l0c + b1 * l1c + b2 * l2c)
                    pos_cov[idx] = 1

    # Dilate both mask and barycentric 3D coordinates by 4 px across UV island borders
    raw_mask = list(mask_img.getdata())
    dilated = raw_mask[:]
    for _ in range(4):
        nxt_m = dilated[:]
        nxt_cov = bytearray(pos_cov)
        for y in range(1, h - 1):
            row = y * w
            for x in range(1, w - 1):
                idx = row + x
                if dilated[idx] == 0:
                    nb = dilated[idx - 1] or dilated[idx + 1] or dilated[idx - w] or dilated[idx + w]
                    if nb:
                        nxt_m[idx] = nb
                if pos_cov[idx] == 0:
                    for n_idx in (idx - 1, idx + 1, idx - w, idx + w):
                        if pos_cov[n_idx]:
                            pos_r[idx] = pos_r[n_idx]
                            pos_g[idx] = pos_g[n_idx]
                            pos_b[idx] = pos_b[n_idx]
                            nxt_cov[idx] = 1
                            break
        dilated = nxt_m
        pos_cov = nxt_cov
    pos_px = list(zip(pos_r, pos_g, pos_b))

    return albedo_img, dilated, pos_px


def compute_region_stats(albedo_img: Image.Image, mask: list[int]):
    px = list(albedo_img.getdata())
    sums = {1: [0.0, 0], 2: [0.0, 0], 3: [0.0, 0]}
    skin_r, skin_g, skin_b, skin_n = 0.0, 0.0, 0.0, 0
    for (r, g, b), m in zip(px, mask):
        lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
        if lum < 0.03:
            continue
        if m in sums:
            sums[m][0] += lum
            sums[m][1] += 1
        elif m == 5:
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            if lum > 0.44 and rf > bf * 1.18 and (rf - bf) > 0.08:
                skin_r += rf
                skin_g += gf
                skin_b += bf
                skin_n += 1
    avg_lum = {k: (v[0] / max(1, v[1])) for k, v in sums.items()}
    base_skin = (
        (skin_r / skin_n, skin_g / skin_n, skin_b / skin_n)
        if skin_n > 20
        else (0.76, 0.57, 0.47)
    )
    return avg_lum, base_skin


def evaluate_tailored_garment(
    style: str,
    eff_m: int,
    x3: float,
    th: float,
    z3: float,
    shirt_col: tuple[float, float, float],
    trim_col: tuple[float, float, float],
    trouser_col: tuple[float, float, float],
    accent_col: tuple[float, float, float],
) -> tuple[tuple[float, float, float] | None, float]:
    """Returns (override_rgb, spec_boost) for crisp tailored garments on torso/legs (eff_m in 1, 2, 7)."""
    if eff_m not in (1, 2, 7):
        return None, 0.0
    ax = abs(x3)
    in_torso_core = ax < 0.215  # excludes arms/sleeves
    is_front = z3 > 0.015

    # Universal dark leather belt at waist unless robe/apron overrides
    belt_col = (0.17, 0.12, 0.08)
    buckle_col = (0.82, 0.66, 0.26)

    if style == "festive_coat":
        # Royal Umbrakar Navy coat extending down to mid-thigh + gold brocade lapel/placket + gold sash!
        if in_torso_core and 0.40 <= th <= 0.83:
            if is_front and ax < 0.044 and th <= 0.81:
                # Gold brocade center lapel + vertical piping
                if ax > 0.030 or (ax < 0.008 and int((th * 100)) % 9 < 3):
                    return trim_col, 0.18
                return (0.07, 0.16, 0.34), 0.0
            if 0.555 <= th <= 0.590:
                return (trim_col if ax < 0.045 and is_front else belt_col), 0.10
            if 0.40 <= th <= 0.422:
                return trim_col, 0.14  # gold coat hem border!
            return shirt_col, 0.0

    elif style == "guard_cuirass":
        # Dark gambeson sleeves + gleaming steel cuirass chestplate + leather straps + blue tabard!
        if in_torso_core and 0.585 <= th <= 0.820:
            # Leather shoulder straps
            if th >= 0.765 and 0.105 <= ax <= 0.155:
                return belt_col, 0.0
            # Steel chest & back cuirass with clean beveled border and metallic specular sheen
            steel_base = (0.58, 0.63, 0.70)
            steel_rim = (0.30, 0.36, 0.44)
            if 0.585 <= th <= 0.605 or th >= 0.805 or ax >= 0.195:
                return steel_rim, 0.16
            if is_front and ax < 0.042 and 0.66 <= th <= 0.75:
                # Subtle Umbrakar blue crest emblem on steel chestplate
                return accent_col, 0.12
            return steel_base, 0.24
        if in_torso_core and 0.552 <= th < 0.585:
            return (buckle_col if (is_front and ax < 0.032) else belt_col), 0.10
        if in_torso_core and is_front and 0.39 <= th < 0.552 and ax < 0.115:
            # Heraldic blue guard tabard over dark trousers
            return (trim_col if ax > 0.095 or th < 0.41 else accent_col), 0.0

    elif style == "smith_apron":
        # Charcoal smith tunic + dark heavy saddle-leather blacksmith apron + shoulder straps + rivets!
        apron_col = accent_col
        apron_edge = (apron_col[0] * 0.72, apron_col[1] * 0.72, apron_col[2] * 0.72)
        if in_torso_core and 0.558 <= th <= 0.590:
            return (buckle_col if (is_front and ax < 0.026) else belt_col), 0.08
        if in_torso_core and is_front and 0.35 <= th <= 0.775 and ax < 0.155:
            if ax > 0.140 or th < 0.370 or th > 0.758:
                return apron_edge, 0.04
            # Small brass rivets at top corners of apron bib
            if 0.735 <= th <= 0.755 and 0.115 <= ax <= 0.135:
                return buckle_col, 0.20
            return apron_col, 0.05
        if in_torso_core and 0.755 <= th <= 0.825 and 0.095 <= ax <= 0.138:
            return apron_edge, 0.04  # leather bib straps over shoulders

    elif style == "butcher_apron":
        # Deep burgundy butcher shirt + clean crisp cream-linen butcher apron + thin navy stripe!
        apron_col = (0.86, 0.84, 0.79)
        stripe_col = (0.16, 0.28, 0.48)
        if in_torso_core and 0.558 <= th <= 0.585:
            return (0.76, 0.74, 0.69), 0.0  # apron waist tie around back
        if in_torso_core and is_front and 0.36 <= th <= 0.775 and ax < 0.155:
            if (0.125 <= ax <= 0.138) or (0.375 <= th <= 0.390):
                return stripe_col, 0.0
            return apron_col, 0.0
        if in_torso_core and 0.755 <= th <= 0.825 and 0.095 <= ax <= 0.132:
            return apron_col, 0.0  # apron neck straps

    elif style == "merchant_vest":
        # Colored tunic sleeves + tailored buttoned waistcoat/vest over chest + brass buttons!
        vest_col = accent_col
        vest_trim = trim_col
        if in_torso_core and 0.545 <= th <= 0.820:
            if is_front and ax < 0.036 and th > 0.72:
                return shirt_col, 0.0  # V-neck shirt opening!
            if is_front and ax < 0.014 and 0.56 <= th <= 0.72:
                # Placket + brass buttons
                if int(th * 100) % 5 == 0:
                    return buckle_col, 0.22
                return (vest_col[0] * 0.75, vest_col[1] * 0.75, vest_col[2] * 0.75), 0.0
            if 0.545 <= th <= 0.568:
                return vest_trim, 0.08
            return vest_col, 0.0

    elif style == "wizard_robe":
        # Deep midnight arcane blue full-length robe + gold & ice-blue vertical stole + gold rune hem!
        if in_torso_core and 0.22 <= th <= 0.83:
            if 0.555 <= th <= 0.592:
                return trim_col, 0.15  # gold sash belt
            if is_front and ax < 0.056 and 0.25 <= th <= 0.82:
                if ax > 0.042:
                    return trim_col, 0.18
                return accent_col, 0.08  # azure inner stole
            if 0.22 <= th <= 0.252:
                return trim_col, 0.16  # gold robe hem
            return shirt_col, 0.0

    elif style == "witch_dress":
        # Moss-green sleeves + deep plum-violet bodice & long skirt + dark laced waist corset!
        if in_torso_core and 0.20 <= th <= 0.82:
            if 0.535 <= th <= 0.655:
                # Dark laced corset belt
                if is_front and ax < 0.032 and int(th * 120) % 4 < 2:
                    return (0.72, 0.76, 0.82), 0.15  # silver corset lacing
                return (0.14, 0.10, 0.17), 0.04
            if 0.20 <= th <= 0.232:
                return (0.20, 0.44, 0.28), 0.06  # moss-emerald hem trim
            return accent_col, 0.0

    elif style == "temple_stole":
        # Deep Umbrakar Navy cassock + crisp Two-Arches ceremonial stole (parallel Ice-Blue & Gold bands)!
        if in_torso_core and 0.24 <= th <= 0.83:
            if 0.555 <= th <= 0.588:
                return trim_col, 0.12  # gold cord belt
            if is_front and 0.032 <= ax <= 0.092 and 0.30 <= th <= 0.825:
                if ax < 0.042 or ax > 0.082:
                    return trim_col, 0.18  # gold edge piping
                return accent_col, 0.10  # Ice-Blue Two-Arches stole!
            return shirt_col, 0.0

    elif style == "farm_tunic":
        # Earthy linen shirt + tailored rustic leather/wool vest & belt
        if in_torso_core and 0.555 <= th <= 0.590:
            return (buckle_col if (is_front and ax < 0.028) else belt_col), 0.08
        if in_torso_core and 0.590 < th <= 0.810:
            if is_front and ax < 0.048:
                return shirt_col, 0.0  # open linen shirt front
            return accent_col, 0.0

    elif style == "farm_blouse":
        # Warm blouse sleeves + rustic bodice & clean harvest apron over skirt!
        if in_torso_core and 0.30 <= th <= 0.56:
            if is_front and ax < 0.16:
                return trim_col, 0.0  # harvest apron front!
            return trouser_col, 0.0  # long peasant skirt
        if in_torso_core and 0.56 <= th <= 0.76:
            if is_front and ax < 0.035 and th > 0.67:
                return shirt_col, 0.0
            return accent_col, 0.0  # laced peasant bodice

    elif style == "lantern_jacket":
        # Weatherproof Umbrakar steel-blue oilskin jacket + dark navy storm placket + brass buttons + belt!
        if in_torso_core and 0.48 <= th <= 0.83:
            if 0.555 <= th <= 0.588:
                return (buckle_col if (is_front and ax < 0.028) else belt_col), 0.10
            if is_front and ax < 0.036:
                if ax < 0.012 and int(th * 100) % 6 == 0:
                    return buckle_col, 0.24
                return (0.09, 0.22, 0.40), 0.04
            if 0.48 <= th <= 0.502:
                return trim_col, 0.10
            return shirt_col, 0.04

    return None, 0.0


def generate_variant_texture(
    base_albedo: Image.Image,
    mask: list[int],
    pos_px: list[tuple[int, int, int]],
    avg_lum: dict[int, float],
    base_skin: tuple[float, float, float],
    spec: dict,
    is_female_base: bool,
    keep_original_head: bool = False,
) -> Image.Image:
    w, h = base_albedo.size
    src_px = list(base_albedo.getdata())

    shirt_col = hex_rgb(spec["shirt"])
    trim_col = hex_rgb(spec.get("trim", spec["shirt"]))
    trouser_col = hex_rgb(spec["trousers"])
    boot_col = hex_rgb(spec.get("boots", "#26201B"))
    accent_col = hex_rgb(spec.get("accent", spec["shirt"]))
    skin_target = hex_rgb(spec.get("skin", "#DFB89A"))
    hair_col = hex_rgb(spec.get("hair", "#3B281B"))
    has_beard = bool(spec.get("has_beard", False))
    flour_dust = float(spec.get("flour_dust", 0.0))
    soot_dust = float(spec.get("soot_dust", 0.0))
    weave_str = float(spec.get("weave", 0.040))
    garment_style = str(spec.get("garment", ""))

    sk_scale = (
        clamp01(skin_target[0] / max(0.25, base_skin[0]) * 0.55 + 0.45),
        clamp01(skin_target[1] / max(0.20, base_skin[1]) * 0.55 + 0.45),
        clamp01(skin_target[2] / max(0.15, base_skin[2]) * 0.55 + 0.45),
    )
    clean_skin = (
        clamp01(base_skin[0] * sk_scale[0]),
        clamp01(base_skin[1] * sk_scale[1]),
        clamp01(base_skin[2] * sk_scale[2]),
    )

    lum_shirt = max(0.35, avg_lum.get(1, 0.72))
    lum_trouser = max(0.20, avg_lum.get(2, 0.36))
    lum_boot = max(0.12, avg_lum.get(3, 0.22))

    out_px = [(0, 0, 0)] * (w * h)
    cleaned_mask = bytearray(w * h)

    for idx in range(w * h):
        r, g, b = src_px[idx]
        m = mask[idx]
        if m == 0 or (r < 6 and g < 6 and b < 6):
            out_px[idx] = (r, g, b)
            continue

        rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
        lum = 0.299 * rf + 0.587 * gf + 0.114 * bf
        sat = max(rf, gf, bf) - min(rf, gf, bf)
        y_coord = idx // w
        x_coord = idx - y_coord * w
        weave = 1.0 + weave_str * (((x_coord ^ y_coord) & 3) - 1.5) * 0.35

        eff_m = m
        if m == 2 and lum > 0.45 and (rf - gf) < 0.08:
            eff_m = 1
        elif m == 2 and lum < 0.22 and sat < 0.08:
            eff_m = 3
        elif m in (1, 7) and (rf - gf) >= 0.095 and (rf - bf) >= 0.14 and lum > 0.36:
            eff_m = 4
        elif m == 4 and lum > 0.50 and (rf - gf) < 0.068:
            eff_m = 7

        # Keep original player head/hands intact for player torso textures!
        if keep_original_head and eff_m in (4, 5, 6):
            out_px[idx] = (r, g, b)
            continue

        if eff_m in (1, 2, 7):
            pr, pg, pb = pos_px[idx]
            x3 = (pr / 255.0) * 1.60 - 0.80
            th = pg / 255.0
            z3 = (pb / 255.0) * 0.80 - 0.40
            g_col, spec_boost = evaluate_tailored_garment(
                garment_style, eff_m, x3, th, z3, shirt_col, trim_col, trouser_col, accent_col
            )
            if g_col is not None:
                base_l = lum_shirt if eff_m in (1, 7) else lum_trouser
                shade = clamp01(0.32 + 0.74 * (lum / base_l) + spec_boost * 0.35) * weave
                cr = g_col[0] * shade + spec_boost * 0.08
                cg = g_col[1] * shade + spec_boost * 0.08
                cb = g_col[2] * shade + spec_boost * 0.09
                if soot_dust > 0.0:
                    s_val = soot_dust * 0.65 * (0.5 + 0.5 * math.sin(x_coord * 0.07 + y_coord * 0.03))
                    cr *= (1.0 - s_val); cg *= (1.0 - s_val); cb *= (1.0 - s_val)
                if flour_dust > 0.0:
                    d_val = flour_dust * 0.75 * (0.5 + 0.5 * math.sin(x_coord * 0.045) * math.cos(y_coord * 0.052))
                    cr = cr * (1.0 - d_val) + 0.90 * d_val
                    cg = cg * (1.0 - d_val) + 0.87 * d_val
                    cb = cb * (1.0 - d_val) + 0.80 * d_val
                out_px[idx] = (int(clamp01(cr) * 255), int(clamp01(cg) * 255), int(clamp01(cb) * 255))
                continue

        if eff_m == 1:
            shade = clamp01(0.28 + 0.78 * (lum / lum_shirt)) * weave
            cr = shirt_col[0] * shade
            cg = shirt_col[1] * shade
            cb = shirt_col[2] * shade
            if flour_dust > 0.0:
                d_val = flour_dust * (0.5 + 0.5 * math.sin(x_coord * 0.045) * math.cos(y_coord * 0.052))
                cr = cr * (1.0 - d_val) + 0.90 * d_val
                cg = cg * (1.0 - d_val) + 0.87 * d_val
                cb = cb * (1.0 - d_val) + 0.80 * d_val
            if soot_dust > 0.0:
                s_val = soot_dust * (0.5 + 0.5 * math.sin(x_coord * 0.07 + y_coord * 0.03))
                cr *= (1.0 - s_val); cg *= (1.0 - s_val); cb *= (1.0 - s_val)
            out_px[idx] = (int(clamp01(cr) * 255), int(clamp01(cg) * 255), int(clamp01(cb) * 255))

        elif eff_m == 7:
            shade = clamp01(0.32 + 0.74 * (lum / lum_shirt)) * weave
            out_px[idx] = (
                int(clamp01(trim_col[0] * shade) * 255),
                int(clamp01(trim_col[1] * shade) * 255),
                int(clamp01(trim_col[2] * shade) * 255),
            )

        elif eff_m == 2:
            shade = clamp01(0.28 + 0.82 * (lum / lum_trouser)) * weave
            cr = trouser_col[0] * shade
            cg = trouser_col[1] * shade
            cb = trouser_col[2] * shade
            if flour_dust > 0.0:
                d_val = flour_dust * 0.55 * (0.5 + 0.5 * math.cos(x_coord * 0.05 + y_coord * 0.04))
                cr = cr * (1.0 - d_val) + 0.88 * d_val
                cg = cg * (1.0 - d_val) + 0.85 * d_val
                cb = cb * (1.0 - d_val) + 0.78 * d_val
            out_px[idx] = (int(clamp01(cr) * 255), int(clamp01(cg) * 255), int(clamp01(cb) * 255))

        elif eff_m == 3:
            shade = clamp01(0.30 + 0.80 * (lum / lum_boot))
            out_px[idx] = (
                int(clamp01(boot_col[0] * shade) * 255),
                int(clamp01(boot_col[1] * shade) * 255),
                int(clamp01(boot_col[2] * shade) * 255),
            )

        elif eff_m == 4:
            out_px[idx] = (
                int(clamp01(rf * sk_scale[0]) * 255),
                int(clamp01(gf * sk_scale[1]) * 255),
                int(clamp01(bf * sk_scale[2]) * 255),
            )

        elif eff_m == 5:
            is_warm_skin = (rf > bf * 1.14 and lum > 0.36)
            is_white_eye = (lum > 0.68 and sat < 0.14)
            if is_warm_skin or is_white_eye:
                out_px[idx] = (
                    int(clamp01(rf * sk_scale[0]) * 255),
                    int(clamp01(gf * sk_scale[1]) * 255),
                    int(clamp01(bf * sk_scale[2]) * 255),
                )
            elif lum < 0.42:
                h_shade = clamp01(0.35 + (lum / 0.28) * 0.65)
                out_px[idx] = (
                    int(clamp01(hair_col[0] * h_shade) * 255),
                    int(clamp01(hair_col[1] * h_shade) * 255),
                    int(clamp01(hair_col[2] * h_shade) * 255),
                )
            else:
                out_px[idx] = (
                    int(clamp01(rf * sk_scale[0]) * 255),
                    int(clamp01(gf * sk_scale[1]) * 255),
                    int(clamp01(bf * sk_scale[2]) * 255),
                )

        elif eff_m == 6:
            is_hair_or_stubble = (lum < 0.46) or (rf - bf < 0.085 and lum < 0.56)
            if has_beard and not is_female_base:
                if is_hair_or_stubble:
                    h_shade = clamp01(0.35 + (lum / 0.32) * 0.68)
                    out_px[idx] = (
                        int(clamp01(hair_col[0] * h_shade) * 255),
                        int(clamp01(hair_col[1] * h_shade) * 255),
                        int(clamp01(hair_col[2] * h_shade) * 255),
                    )
                else:
                    out_px[idx] = (
                        int(clamp01(rf * sk_scale[0]) * 255),
                        int(clamp01(gf * sk_scale[1]) * 255),
                        int(clamp01(bf * sk_scale[2]) * 255),
                    )
            else:
                if is_hair_or_stubble:
                    contour = clamp01(0.84 + 0.16 * (lum / 0.46))
                    out_px[idx] = (
                        int(clamp01(clean_skin[0] * contour) * 255),
                        int(clamp01(clean_skin[1] * contour) * 255),
                        int(clamp01(clean_skin[2] * contour) * 255),
                    )
                    cleaned_mask[idx] = 255
                else:
                    out_px[idx] = (
                        int(clamp01(rf * sk_scale[0]) * 255),
                        int(clamp01(gf * sk_scale[1]) * 255),
                        int(clamp01(bf * sk_scale[2]) * 255),
                    )

    img = Image.new("RGB", (w, h))
    img.putdata(out_px)

    if not has_beard and not keep_original_head:
        cm_img = Image.frombytes("L", (w, h), bytes(cleaned_mask))
        cm_soft = cm_img.filter(ImageFilter.GaussianBlur(radius=3.0))
        img_blur = img.filter(ImageFilter.GaussianBlur(radius=2.2))
        img = Image.composite(img_blur, img, cm_soft)

    return img


OUTFIT_TEXTURE_SPECS = {
    "buergermeister": {
        "gender": "male", "has_beard": True, "garment": "festive_coat",
        "shirt": "#123262", "trim": "#D6AF42", "accent": "#1E5AA8",
        "trousers": "#0E1C34", "boots": "#1E1917",
        "skin": "#E4C0A2", "hair": "#A6ABB4", "weave": 0.035,
    },
    "wache": {
        "gender": "male", "has_beard": False, "garment": "guard_cuirass",
        "shirt": "#1E2B3E", "trim": "#D6AF42", "accent": "#1D63B8",
        "trousers": "#242A32", "boots": "#1A1B1E",
        "skin": "#DAB08E", "hair": "#352418", "weave": 0.040,
    },
    "schmied": {
        "gender": "male", "has_beard": True, "garment": "smith_apron",
        "shirt": "#2C2826", "trim": "#5B3B24", "accent": "#5A3820",
        "trousers": "#30231A", "boots": "#1E1611",
        "skin": "#CE9D79", "hair": "#281C14", "soot_dust": 0.12, "weave": 0.050,
    },
    "metzger": {
        "gender": "male", "has_beard": False, "garment": "butcher_apron",
        "shirt": "#702624", "trim": "#4A1C19", "accent": "#EAE7DF",
        "trousers": "#2E333B", "boots": "#1E1B1A",
        "skin": "#E6BE9F", "hair": "#4B301E", "weave": 0.045,
    },
    "haendler": {
        "gender": "male", "has_beard": False, "garment": "merchant_vest",
        "shirt": "#256475", "trim": "#C99F44", "accent": "#7A522C",
        "trousers": "#3E2D20", "boots": "#2A1F16",
        "skin": "#DFB490", "hair": "#4A311D", "weave": 0.040,
    },
    "zauberer": {
        "gender": "male", "has_beard": True, "garment": "wizard_robe",
        "shirt": "#152E60", "trim": "#D8B044", "accent": "#2E86DE",
        "trousers": "#111F3E", "boots": "#1A1E2B",
        "skin": "#E7C5A8", "hair": "#D0D6DE", "weave": 0.035,
    },
    "prediger": {
        "gender": "male", "has_beard": True, "garment": "temple_stole",
        "shirt": "#3C3A36", "trim": "#D4AE48", "accent": "#2E86DE",
        "trousers": "#2C2B28", "boots": "#221D18",
        "skin": "#E2C3A6", "hair": "#6C6359", "weave": 0.045,
    },
    "hueter": {
        "gender": "male", "has_beard": False, "garment": "temple_stole",
        "shirt": "#143055", "trim": "#D8B24A", "accent": "#8EC8FF",
        "trousers": "#102138", "boots": "#1D2024",
        "skin": "#E6C7AC", "hair": "#5B4A3C", "weave": 0.040,
    },
    "bauer": {
        "gender": "male", "has_beard": True, "garment": "farm_tunic",
        "shirt": "#596B3D", "trim": "#7A5B36", "accent": "#5A4229",
        "trousers": "#4A3826", "boots": "#2C2015",
        "skin": "#D6A883", "hair": "#523821", "weave": 0.055,
    },
    "mueller": {
        "gender": "male", "has_beard": False, "garment": "farm_tunic",
        "shirt": "#96856A", "trim": "#6A5A42", "accent": "#6E5E49",
        "trousers": "#4A4034", "boots": "#2B2219",
        "skin": "#E4C1A3", "hair": "#8C6B43", "flour_dust": 0.22, "weave": 0.050,
    },
    "handwerker": {
        "gender": "male", "has_beard": True, "garment": "smith_apron",
        "shirt": "#6B5030", "trim": "#3C5E44", "accent": "#3B5946",
        "trousers": "#36312C", "boots": "#241D17",
        "skin": "#DCB08C", "hair": "#3D2B1D", "weave": 0.055,
    },
    "fischer": {
        "gender": "male", "has_beard": True, "garment": "lantern_jacket",
        "shirt": "#234C63", "trim": "#B58D3D", "accent": "#1B3B4E",
        "trousers": "#242D35", "boots": "#1B1E21",
        "skin": "#CE9B76", "hair": "#32241A", "weave": 0.055,
    },
    "hexe": {
        "gender": "female", "has_beard": False, "garment": "witch_dress",
        "shirt": "#2B4D32", "trim": "#3E6B47", "accent": "#46235E",
        "trousers": "#2A1838", "boots": "#1C1720",
        "skin": "#E8C8AE", "hair": "#2E1C14", "weave": 0.040,
    },
    "baeuerin": {
        "gender": "female", "has_beard": False, "garment": "farm_blouse",
        "shirt": "#C9AD82", "trim": "#DDD0B6", "accent": "#7A3D28",
        "trousers": "#4A3324", "boots": "#2B1E14",
        "skin": "#E1BB99", "hair": "#633F24", "weave": 0.050,
    },
    "laternenmeisterin": {
        "gender": "female", "has_beard": False, "garment": "lantern_jacket",
        "shirt": "#1B528A", "trim": "#D6A83A", "accent": "#123862",
        "trousers": "#18283D", "boots": "#1C1C20",
        "skin": "#E5C2A4", "hair": "#41291A", "weave": 0.040,
    },
    "haendlerin": {
        "gender": "female", "has_beard": False, "garment": "merchant_vest",
        "shirt": "#8A3F35", "trim": "#C99F44", "accent": "#5A2932",
        "trousers": "#3B2B22", "boots": "#261D17",
        "skin": "#E2B996", "hair": "#6E3824", "weave": 0.040,
    },
    "baumeister": {
        "gender": "male", "has_beard": True, "garment": "merchant_vest",
        "shirt": "#163A5F", "trim": "#D29B44", "accent": "#7C4E28",
        "trousers": "#2C3542", "boots": "#221A14",
        "skin": "#DDB38E", "hair": "#47311E", "weave": 0.048,
    },
}

# Mapping of all 12 wearable player torso clothing items -> outfit spec key
PLAYER_TORSO_ITEM_TO_SPEC = {
    "kleidung_mantel_festlich": "buergermeister",
    "kleidung_brustpanzer_wache": "wache",
    "kleidung_lederschuerze_schmied": "schmied",
    "kleidung_schuerze_metzger": "metzger",
    "kleidung_weste_haendler": "haendler",
    "kleidung_gewand_zauberer": "zauberer",
    "kleidung_kutte_prediger": "hueter",
    "kleidung_hemd_bauer": "bauer",
    "kleidung_kleid_hexe": "hexe",
    "kleidung_bluse_schuerze": "baeuerin",
    "kleidung_jacke_laterne": "laternenmeisterin",
    "kleidung_zunftweste_baumeister": "baumeister",
}


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    print("[NPC-TEX] Loading male & female base meshes and rasterizing UV + 3D coordinate maps...")
    m_albedo, m_mask, m_pos = build_uv_region_maps(MALE_GLB)
    m_avg, m_skin = compute_region_stats(m_albedo, m_mask)

    f_albedo, f_mask, f_pos = build_uv_region_maps(FEMALE_GLB)
    f_avg, f_skin = compute_region_stats(m_albedo, f_mask)

    for oid, spec in OUTFIT_TEXTURE_SPECS.items():
        is_fem = spec["gender"] == "female"
        tex = generate_variant_texture(
            m_albedo,
            f_mask if is_fem else m_mask,
            f_pos if is_fem else m_pos,
            f_avg if is_fem else m_avg,
            f_skin if is_fem else m_skin,
            spec,
            is_fem,
            keep_original_head=False,
        )
        out_path = OUT_DIR / f"body_{oid}.jpg"
        tex.save(out_path, format="JPEG", quality=92, optimize=True)
        print(f"  [NPC] {out_path.relative_to(REPO_ROOT)} ({out_path.stat().st_size} B, style={spec['garment']})")

    for item_id, spec_key in PLAYER_TORSO_ITEM_TO_SPEC.items():
        spec = OUTFIT_TEXTURE_SPECS[spec_key]
        tex = generate_variant_texture(
            m_albedo,
            m_mask,
            m_pos,
            m_avg,
            m_skin,
            spec,
            False,
            keep_original_head=True,
        )
        out_path = OUT_DIR / f"player_torso_{item_id}.jpg"
        tex.save(out_path, format="JPEG", quality=92, optimize=True)
        print(f"  [PLR] {out_path.relative_to(REPO_ROOT)} ({out_path.stat().st_size} B)")

    print(f"[NPC-TEX] Done: {len(OUTFIT_TEXTURE_SPECS)} NPC textures + {len(PLAYER_TORSO_ITEM_TO_SPEC)} player torso textures.")


if __name__ == "__main__":
    main()
