#!/usr/bin/env python3
"""
Deterministischer Textur-Generator fuer Umbrakar: Hollow (Etappe 2).
Erzeugt hochdetaillierte, mipmap-sichere (RGB-dilatierte) botanische Alpha-Karten,
nahtlose Birkenrinde (PBR Diff/Nor/Rough) und geschichtete alpine Schoenwetter-Wolken.
Nutzt ausschliesslich Python-Stdlib + Pillow (deterministisch via festem Seed).
"""

import math
import os
import random
import sys
from PIL import Image, ImageDraw, ImageFilter

OUT_ROOT = "/home/antigravity/erikgoersch0401-design/Umbrakar"
FOLIAGE_ONLY = False
for _arg in sys.argv[1:]:
    if _arg == "--foliage-only":
        FOLIAGE_ONLY = True
    elif not _arg.startswith("-"):
        OUT_ROOT = _arg


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else (hi if v > hi else v)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_rgb(c1, c2, t: float):
    t = clamp(t)
    return (
        int(round(lerp(c1[0], c2[0], t))),
        int(round(lerp(c1[1], c2[1], t))),
        int(round(lerp(c1[2], c2[2], t))),
    )


def jitter_rgb(c, rng: random.Random, amp: int = 12):
    return (
        int(clamp(c[0] + rng.randint(-amp, amp), 0, 255)),
        int(clamp(c[1] + rng.randint(-amp, amp), 0, 255)),
        int(clamp(c[2] + rng.randint(-amp, amp), 0, 255)),
    )


def dilate_alpha_rgb(img: Image.Image, passes: int = 8) -> Image.Image:
    """Fuellt transparente Pixel per schnellem BFS-Ring mit Nachbar-RGB (verhindert Mipmap-Raender)."""
    w, h = img.size
    data = list(img.getdata())
    n = w * h
    rgb = [(p[0], p[1], p[2]) for p in data]
    alpha = [p[3] for p in data]
    filled = bytearray(1 if a > 20 else 0 for a in alpha)

    # Initiale Grenzmenge: transparente Pixel direkt neben opaken Pixeln
    frontier = set()
    for y in range(h):
        row = y * w
        for x in range(w):
            idx = row + x
            if filled[idx]:
                continue
            if (x > 0 and filled[idx - 1]) or (x + 1 < w and filled[idx + 1]) or \
               (y > 0 and filled[idx - w]) or (y + 1 < h and filled[idx + w]):
                frontier.add(idx)

    for _ in range(passes):
        if not frontier:
            break
        updates = []
        next_frontier = set()
        for idx in frontier:
            if filled[idx]:
                continue
            y = idx // w
            x = idx - y * w
            r_s = g_s = b_s = cnt = 0
            for dy in (-1, 0, 1):
                ny = y + dy
                if ny < 0 or ny >= h:
                    continue
                nrow = ny * w
                for dx in (-1, 0, 1):
                    if dx == 0 and dy == 0:
                        continue
                    nx = x + dx
                    if nx < 0 or nx >= w:
                        continue
                    nidx = nrow + nx
                    if filled[nidx]:
                        c = rgb[nidx]
                        r_s += c[0]
                        g_s += c[1]
                        b_s += c[2]
                        cnt += 1
                    else:
                        next_frontier.add(nidx)
            if cnt > 0:
                updates.append((idx, (r_s // cnt, g_s // cnt, b_s // cnt)))
        for idx, col in updates:
            rgb[idx] = col
            filled[idx] = 1
        frontier = next_frontier

    # Restliche weit entfernte transparente Pixel mit gemittelter Grundfarbe fuellen
    r_avg = g_avg = b_avg = cnt = 0
    for idx in range(0, n, 17):
        if alpha[idx] > 80:
            c = rgb[idx]
            r_avg += c[0]
            g_avg += c[1]
            b_avg += c[2]
            cnt += 1
    fallback = (r_avg // cnt, g_avg // cnt, b_avg // cnt) if cnt > 0 else (52, 82, 38)

    out_data = [
        (rgb[i][0], rgb[i][1], rgb[i][2], alpha[i]) if filled[i] else (fallback[0], fallback[1], fallback[2], alpha[i])
        for i in range(n)
    ]
    out = Image.new("RGBA", (w, h))
    out.putdata(out_data)
    return out


def finalize_sprite(hi_img: Image.Image, target_size: int = 512) -> Image.Image:
    # 2 schnelle BFS-Ringe auf 1024 verhindern schwarze Lanczos-Kanten, 8 Ringe auf 512 fuer Mipmaps
    pre = dilate_alpha_rgb(hi_img, passes=2)
    small = pre.resize((target_size, target_size), Image.Resampling.LANCZOS)
    return dilate_alpha_rgb(small, passes=8)


def draw_tapered_curve(draw: ImageDraw.ImageDraw, pts, w_start: float, w_end: float, col_start, col_end, alpha: int = 255):
    n = len(pts) - 1
    if n <= 0:
        return
    for i in range(n):
        t = i / max(1, n)
        w = max(1, int(round(lerp(w_start, w_end, t))))
        c = lerp_rgb(col_start, col_end, t)
        draw.line([pts[i], pts[i + 1]], fill=(c[0], c[1], c[2], alpha), width=w)
        r = w * 0.48
        if r >= 1.2:
            x, y = pts[i]
            draw.ellipse([x - r, y - r, x + r, y + r], fill=(c[0], c[1], c[2], alpha))


def sample_quad_bezier(p0, p1, p2, steps: int):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1.0 - t
        x = mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0]
        y = mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1]
        pts.append((x, y))
    return pts


def draw_shaded_needle_cluster(draw, cx, cy, angle, length, spread, count, col_base, col_tip, rng, width=3):
    for i in range(count):
        frac = (i / max(1, count - 1)) - 0.5
        a = angle + frac * spread + rng.uniform(-0.10, 0.10)
        ln = length * rng.uniform(0.76, 1.18) * (1.0 - abs(frac) * 0.22)
        bend = rng.uniform(-0.20, 0.20)
        mx = cx + math.cos(a) * ln * 0.52 + math.cos(a + 1.57) * ln * bend * 0.35
        my = cy + math.sin(a) * ln * 0.52 + math.sin(a + 1.57) * ln * bend * 0.35
        ex = cx + math.cos(a) * ln
        ey = cy + math.sin(a) * ln
        c0 = jitter_rgb(col_base, rng, 10)
        c1 = jitter_rgb(col_tip, rng, 14)
        mid_c = lerp_rgb(c0, c1, 0.55)
        draw.line([(cx, cy), (mx, my)], fill=(c0[0], c0[1], c0[2], 255), width=max(2, width))
        draw.line([(mx, my), (ex, ey)], fill=(mid_c[0], mid_c[1], mid_c[2], 255), width=max(1, width - 1))
        draw.line([(lerp(mx, ex, 0.45), lerp(my, ey, 0.45)), (ex, ey)], fill=(c1[0], c1[1], c1[2], 255), width=max(1, width - 2))


def draw_oak_leaf(draw, cx, cy, angle, length, width, col_dark, col_mid, col_hi, rng):
    # Organisches Eichenblatt mit gerundeten Lappen + 100% opaker 3D-Schattierung (alpha=255!)
    ca, sa = math.cos(angle), math.sin(angle)
    px, py = -sa, ca
    n_pts = 26
    left_pts = []
    right_pts = []
    for i in range(n_pts + 1):
        t = i / n_pts
        env = math.sin(t * math.pi) ** 0.72 * (0.55 + 0.55 * t)
        lobes = 0.76 + 0.24 * math.sin(t * math.pi * 7.5 - 0.8)
        w = width * 0.5 * env * lobes * (0.92 + 0.14 * math.sin(t * 9.0))
        if t < 0.08:
            w *= t / 0.08
        if t > 0.94:
            w *= (1.0 - t) / 0.06
        ax = cx + ca * (t * length)
        ay = cy + sa * (t * length)
        left_pts.append((ax + px * w, ay + py * w))
        right_pts.append((ax - px * w, ay - py * w))
    poly = left_pts + list(reversed(right_pts))
    c_fill = jitter_rgb(col_mid, rng, 10)
    c_edge = jitter_rgb(col_dark, rng, 8)
    draw.polygon(poly, fill=(c_fill[0], c_fill[1], c_fill[2], 255), outline=(c_edge[0], c_edge[1], c_edge[2], 255))
    # Sonnenzugewandte Blatthaelfte voll opak vorgemischt (kein halbtransparenter Alpha-Ueberschreibfehler!)
    half_poly = left_pts + [(cx + ca * (t / n_pts * length), cy + sa * (t / n_pts * length)) for t in range(n_pts, -1, -1)]
    c_lit = lerp_rgb(c_fill, jitter_rgb(col_hi, rng, 10), 0.52)
    draw.polygon(half_poly, fill=(c_lit[0], c_lit[1], c_lit[2], 255))
    # Mittelrippe & feine Seitenadern (opak vorgemischt)
    vein_col = lerp_rgb(c_lit, (186, 202, 126), 0.45)
    side_vein = lerp_rgb(c_fill, vein_col, 0.55)
    draw.line([(cx, cy), (cx + ca * length * 0.91, cy + sa * length * 0.91)], fill=(vein_col[0], vein_col[1], vein_col[2], 255), width=2)
    for k in range(2, 7):
        tk = k / 8.0
        vx = cx + ca * (tk * length)
        vy = cy + sa * (tk * length)
        vl = width * 0.32 * math.sin(tk * math.pi)
        draw.line([(vx, vy), (vx + (ca * 0.55 + px * 0.8) * vl, vy + (sa * 0.55 + py * 0.8) * vl)], fill=(side_vein[0], side_vein[1], side_vein[2], 255), width=1)
        draw.line([(vx, vy), (vx + (ca * 0.55 - px * 0.8) * vl, vy + (sa * 0.55 - py * 0.8) * vl)], fill=(side_vein[0], side_vein[1], side_vein[2], 255), width=1)


def draw_ovate_leaf(draw, cx, cy, angle, length, width, col_dark, col_mid, col_hi, rng, serrated=False):
    ca, sa = math.cos(angle), math.sin(angle)
    px, py = -sa, ca
    n_pts = 18
    left_pts = []
    right_pts = []
    for i in range(n_pts + 1):
        t = i / n_pts
        env = math.sin(t * math.pi) ** 0.80 * (1.14 - 0.34 * t)
        if serrated and 0.15 < t < 0.92:
            env *= 0.93 + 0.09 * math.sin(t * math.pi * 16.0)
        w = width * 0.5 * env
        ax = cx + ca * (t * length)
        ay = cy + sa * (t * length)
        left_pts.append((ax + px * w, ay + py * w))
        right_pts.append((ax - px * w, ay - py * w))
    poly = left_pts + list(reversed(right_pts))
    c_fill = jitter_rgb(col_mid, rng, 10)
    c_edge = jitter_rgb(col_dark, rng, 8)
    draw.polygon(poly, fill=(c_fill[0], c_fill[1], c_fill[2], 255), outline=(c_edge[0], c_edge[1], c_edge[2], 255))
    half_poly = left_pts + [(cx + ca * (t / n_pts * length), cy + sa * (t / n_pts * length)) for t in range(n_pts, -1, -1)]
    c_lit = lerp_rgb(c_fill, jitter_rgb(col_hi, rng, 10), 0.50)
    draw.polygon(half_poly, fill=(c_lit[0], c_lit[1], c_lit[2], 255))
    vein = lerp_rgb(c_lit, (192, 210, 128), 0.40)
    draw.line([(cx, cy), (cx + ca * length * 0.86, cy + sa * length * 0.86)], fill=(vein[0], vein[1], vein[2], 255), width=2)


def make_spruce_bough() -> Image.Image:
    rng = random.Random(202601)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Natuerlich versetzte, leicht haengende Fichtenzweige mit reichen gefiederten Nebentrieben (Ziel 04 links)
    main_pts = sample_quad_bezier((S * 0.50, S * 0.96), (S * 0.48, S * 0.52), (S * 0.51, S * 0.06), 18)
    side_twigs = []
    for side_idx in range(13):
        frac = side_idx / 12.0
        for sign in (-1, 1):
            stagger = (0.025 if sign > 0 else -0.020) * (1.0 - frac * 0.4)
            f_use = clamp(frac + stagger, 0.0, 0.98)
            sy = lerp(S * 0.86, S * 0.13, f_use)
            sx = S * 0.50 + math.sin(f_use * 3.4) * 14.0
            span = lerp(S * 0.45, S * 0.14, f_use ** 0.80) * rng.uniform(0.88, 1.10)
            ang = -math.pi * 0.5 + sign * lerp(1.24, 0.48, f_use) + rng.uniform(-0.08, 0.08)
            p0 = (sx, sy)
            p1 = (sx + math.cos(ang) * span * 0.54, sy + math.sin(ang) * span * 0.40 + span * 0.16)
            p2 = (sx + math.cos(ang) * span, sy + math.sin(ang) * span * 0.68 + span * 0.24)
            bpts = sample_quad_bezier(p0, p1, p2, 11)
            side_twigs.append((f_use, bpts, span))
            # Haengende kleine Nebentriebe fuer organische Fichten-Fuelle statt Kamm-Optik
            if f_use < 0.78:
                mid = bpts[5]
                sub_span = span * 0.36
                sub_ang = ang + sign * 0.45 + 0.25 * sign
                sp2 = (mid[0] + math.cos(sub_ang) * sub_span, mid[1] + abs(math.sin(sub_ang)) * sub_span * 0.65 + sub_span * 0.22)
                side_twigs.append((f_use + 0.05, sample_quad_bezier(mid, ((mid[0] + sp2[0]) * 0.5, (mid[1] + sp2[1]) * 0.5 + 14.0), sp2, 7), sub_span))

    # 1. Tiefe Schattennadeln fuer dichtes Volumen
    for f_use, bpts, _sp in side_twigs:
        for k in range(1, len(bpts)):
            kt = k / (len(bpts) - 1)
            bx, by = bpts[k]
            ba = math.atan2(bpts[k][1] - bpts[k - 1][1], bpts[k][0] - bpts[k - 1][0])
            draw_shaded_needle_cluster(draw, bx, by, ba, lerp(44, 28, kt), 2.35, 9, (18, 42, 22), (34, 68, 32), rng, width=6)

    # 2. Holzzweige
    draw_tapered_curve(draw, main_pts, 18, 4, (74, 52, 36), (96, 68, 44))
    for f_use, bpts, _sp in side_twigs:
        draw_tapered_curve(draw, bpts, lerp(8, 3, f_use), 2, (78, 54, 36), (102, 72, 46))

    # 3. Sonnenbeleuchtete Vordergrund-Nadeln & frische Maigruen-Spitzen
    for f_use, bpts, _sp in side_twigs:
        for k in range(1, len(bpts)):
            kt = k / (len(bpts) - 1)
            bx, by = bpts[k]
            ba = math.atan2(bpts[k][1] - bpts[k - 1][1], bpts[k][0] - bpts[k - 1][0])
            c_b = lerp_rgb((30, 62, 28), (52, 88, 40), kt * 0.5 + f_use * 0.5)
            c_t = lerp_rgb((62, 102, 44), (114, 150, 68), kt * 0.65 + f_use * 0.35)
            draw_shaded_needle_cluster(draw, bx, by, ba, lerp(42, 26, kt), 2.15, 11, c_b, c_t, rng, width=4)

    for k in range(1, len(main_pts)):
        kt = k / (len(main_pts) - 1)
        bx, by = main_pts[k]
        draw_shaded_needle_cluster(draw, bx, by, -math.pi * 0.5, lerp(46, 30, kt), 2.25, 12, (30, 62, 28), (98, 138, 62), rng, width=5)
    return finalize_sprite(img, 512)


def make_fir_bough() -> Image.Image:
    rng = random.Random(202602)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Weiss-Tanne: dichte, breit gekaemmte waagerechte Etagen in sattem Tannen-Blaugruen (Ziel 04 Mitte)
    main_pts = sample_quad_bezier((S * 0.50, S * 0.96), (S * 0.51, S * 0.52), (S * 0.50, S * 0.06), 16)
    # 1. Tiefe Schattennadeln
    for row in range(13):
        frac = row / 12.0
        sy = lerp(S * 0.87, S * 0.12, frac)
        span = lerp(S * 0.45, S * 0.17, frac ** 0.78)
        for sign in (-1, 1):
            ang = -math.pi * 0.5 + sign * lerp(1.32, 0.74, frac)
            p0 = (S * 0.50, sy)
            p1 = (S * 0.50 + math.cos(ang) * span * 0.5, sy + math.sin(ang) * span * 0.5)
            p2 = (S * 0.50 + math.cos(ang) * span, sy + math.sin(ang) * span * 0.86)
            bpts = sample_quad_bezier(p0, p1, p2, 11)
            for k in range(1, len(bpts)):
                bx, by = bpts[k]
                ba = math.atan2(bpts[k][1] - bpts[k - 1][1], bpts[k][0] - bpts[k - 1][0])
                draw_shaded_needle_cluster(draw, bx, by, ba, 40, 2.25, 8, (15, 38, 28), (28, 60, 42), rng, width=6)

    draw_tapered_curve(draw, main_pts, 20, 5, (68, 52, 40), (88, 68, 52))
    # 2. Gekaemmte volle Tannen-Nadeln oben
    for row in range(13):
        frac = row / 12.0
        sy = lerp(S * 0.87, S * 0.11, frac)
        span = lerp(S * 0.45, S * 0.17, frac ** 0.78)
        for sign in (-1, 1):
            ang = -math.pi * 0.5 + sign * lerp(1.30, 0.70, frac)
            p0 = (S * 0.50, sy)
            p1 = (S * 0.50 + math.cos(ang) * span * 0.5, sy + math.sin(ang) * span * 0.5)
            p2 = (S * 0.50 + math.cos(ang) * span, sy + math.sin(ang) * span * 0.86)
            bpts = sample_quad_bezier(p0, p1, p2, 12)
            draw_tapered_curve(draw, bpts, lerp(9, 4, frac), 2, (74, 56, 42), (92, 72, 54))
            for k in range(1, len(bpts)):
                kt = k / (len(bpts) - 1)
                bx, by = bpts[k]
                ba = math.atan2(bpts[k][1] - bpts[k - 1][1], bpts[k][0] - bpts[k - 1][0])
                c_b = lerp_rgb((24, 58, 40), (42, 82, 54), kt * 0.5 + frac * 0.5)
                c_t = lerp_rgb((54, 96, 62), (92, 134, 82), kt * 0.6 + frac * 0.4)
                draw_shaded_needle_cluster(draw, bx, by, ba, lerp(42, 30, kt), 2.1, 10, c_b, c_t, rng, width=5)

    for k in range(1, len(main_pts)):
        bx, by = main_pts[k]
        draw_shaded_needle_cluster(draw, bx, by, -math.pi * 0.5, 42, 2.2, 10, (24, 58, 40), (86, 126, 76), rng, width=5)
    return finalize_sprite(img, 512)


def make_pine_bough() -> Image.Image:
    rng = random.Random(202603)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Wald-Kiefer (Ziel 04 rechts): rotbraune knorrige Zweiggabeln + luftige lange Kiefernnadel-Bueschel
    trunk = sample_quad_bezier((S * 0.50, S * 0.96), (S * 0.48, S * 0.72), (S * 0.51, S * 0.36), 12)
    draw_tapered_curve(draw, trunk, 22, 10, (124, 72, 42), (154, 92, 52))

    # Verzweigungen
    tuft_centers = []
    branches = [
        ((S * 0.49, S * 0.74), (S * 0.34, S * 0.64), (S * 0.21, S * 0.56)),
        ((S * 0.50, S * 0.70), (S * 0.66, S * 0.62), (S * 0.79, S * 0.54)),
        ((S * 0.50, S * 0.56), (S * 0.32, S * 0.42), (S * 0.19, S * 0.34)),
        ((S * 0.50, S * 0.52), (S * 0.68, S * 0.40), (S * 0.82, S * 0.32)),
        ((S * 0.50, S * 0.40), (S * 0.40, S * 0.26), (S * 0.32, S * 0.18)),
        ((S * 0.51, S * 0.38), (S * 0.60, S * 0.25), (S * 0.68, S * 0.18)),
        ((S * 0.51, S * 0.36), (S * 0.50, S * 0.22), (S * 0.50, S * 0.13)),
    ]
    for p0, p1, p2 in branches:
        pts = sample_quad_bezier(p0, p1, p2, 10)
        draw_tapered_curve(draw, pts, 13, 4, (132, 78, 46), (162, 100, 56))
        tuft_centers.append((p1, 0.82))
        tuft_centers.append((p2, 1.05))
        # Kleine Nebentriebe
        mid = pts[6]
        for sgn in (-1, 1):
            sp = (mid[0] + sgn * 68, mid[1] - 48)
            draw_tapered_curve(draw, [mid, sp], 6, 3, (142, 86, 50), (164, 104, 60))
            tuft_centers.append((sp, 0.78))

    # 1. Dunklere innere Kiefern-Nadelpolster
    for (cx, cy), sc in tuft_centers:
        for k in range(3):
            ox = cx + rng.uniform(-24, 24) * sc
            oy = cy + rng.uniform(-18, 22) * sc
            draw_shaded_needle_cluster(draw, ox, oy, -math.pi * 0.5 + rng.uniform(-0.8, 0.8), 78 * sc, 5.4, 22, (28, 54, 34), (48, 82, 50), rng, width=4)
    # 2. Sonnenbeschienene lange grau-gruene Kiefernnadel-Rosetten
    for (cx, cy), sc in tuft_centers:
        for k in range(4):
            ox = cx + rng.uniform(-30, 30) * sc
            oy = cy + rng.uniform(-26, 16) * sc
            draw_shaded_needle_cluster(draw, ox, oy, -math.pi * 0.5 + rng.uniform(-0.6, 0.6), 86 * sc, 4.6, 26, (44, 78, 48), (104, 136, 86), rng, width=3)
    return finalize_sprite(img, 512)


def make_oak_leaves() -> Image.Image:
    rng = random.Random(202604)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Knorrige Eichenzweige
    main = sample_quad_bezier((S * 0.50, S * 0.96), (S * 0.47, S * 0.58), (S * 0.52, S * 0.16), 14)
    draw_tapered_curve(draw, main, 16, 4, (78, 58, 40), (98, 76, 52))
    twig_paths = [main]
    for p0, p1, p2 in [
        ((S * 0.49, S * 0.74), (S * 0.34, S * 0.64), (S * 0.22, S * 0.50)),
        ((S * 0.50, S * 0.68), (S * 0.66, S * 0.58), (S * 0.78, S * 0.44)),
        ((S * 0.49, S * 0.50), (S * 0.34, S * 0.38), (S * 0.24, S * 0.24)),
        ((S * 0.51, S * 0.46), (S * 0.67, S * 0.34), (S * 0.76, S * 0.22)),
    ]:
        tp = sample_quad_bezier(p0, p1, p2, 10)
        draw_tapered_curve(draw, tp, 9, 3, (82, 62, 42), (104, 82, 56))
        twig_paths.append(tp)

    # 3 Tiefenlagen organischer Eichenblaetter (Schatten -> Mittel -> Sonnenlicht-Kronenrand)
    layers = [
        (48, (26, 54, 22), (42, 76, 30), (58, 96, 38), 115, 74),
        (56, (38, 74, 28), (62, 104, 40), (88, 130, 52), 110, 68),
        (44, (54, 92, 34), (84, 128, 48), (122, 162, 66), 98, 60),
    ]
    for count, cd, cm, ch, ln_base, w_base in layers:
        for _ in range(count):
            tp = rng.choice(twig_paths)
            pt = rng.choice(tp[2:])
            ox = pt[0] + rng.uniform(-95, 95)
            oy = pt[1] + rng.uniform(-85, 85)
            # Natuerliche Kronen-Huellkurve einhalten (nicht abgeschnitten am Bildrand!)
            dx = (ox - S * 0.5) / (S * 0.42)
            dy = (oy - S * 0.46) / (S * 0.40)
            if dx * dx + dy * dy > 1.0:
                continue
            ang = math.atan2(oy - S * 0.68, ox - S * 0.50) + rng.uniform(-0.85, 0.85)
            sc = rng.uniform(0.76, 1.18)
            draw_oak_leaf(draw, ox, oy, ang, ln_base * sc, w_base * sc, cd, cm, ch, rng)
    return finalize_sprite(img, 512)


def make_birch_leaves() -> Image.Image:
    rng = random.Random(202605)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Feine, grazile Birkenzweige (luftige lichtdurchlaessige Krone wie Ziel 05)
    stems = []
    for i in range(7):
        frac = (i / 6.0) - 0.5
        p0 = (S * 0.50 + frac * 45, S * 0.96)
        p1 = (S * 0.50 + frac * 220, S * 0.54 + abs(frac) * 50)
        p2 = (S * 0.50 + frac * 390, S * 0.14 + abs(frac) * 140)
        pts = sample_quad_bezier(p0, p1, p2, 14)
        draw_tapered_curve(draw, pts, 7, 2, (92, 74, 58), (118, 96, 74))
        stems.append(pts)

    # 3 Schichten zarter gesaegter Birkenblaetter in frischem Maigruen / Gelbgruen
    layers = [
        (55, (44, 78, 28), (66, 108, 38), (92, 136, 48)),
        (65, (60, 98, 34), (92, 138, 48), (126, 168, 62)),
        (50, (78, 118, 40), (118, 160, 56), (156, 192, 76)),
    ]
    for count, cd, cm, ch in layers:
        for _ in range(count):
            pts = rng.choice(stems)
            idx = rng.randint(3, len(pts) - 1)
            px, py = pts[idx]
            ox = px + rng.uniform(-62, 62)
            oy = py + rng.uniform(-55, 55)
            if ox < 50 or ox > S - 50 or oy < 45 or oy > S - 80:
                continue
            ang = rng.uniform(-math.pi, math.pi)
            ln = rng.uniform(52, 82)
            wd = ln * rng.uniform(0.56, 0.72)
            draw_ovate_leaf(draw, ox, oy, ang, ln, wd, cd, cm, ch, rng, serrated=True)
    return finalize_sprite(img, 512)


def make_willow_fronds() -> Image.Image:
    rng = random.Random(202606)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Weide (Ziel 05): viele feine herabhaengende Zweigschleier mit schmalen lanzettlichen Blaettern
    strands = 14
    for i in range(strands):
        x0 = lerp(S * 0.08, S * 0.92, i / (strands - 1)) + rng.uniform(-16, 16)
        len_f = rng.uniform(0.70, 0.95)
        sway = rng.uniform(-45, 45)
        pts = sample_quad_bezier((x0, S * 0.02), (x0 + sway * 0.5, S * len_f * 0.52), (x0 + sway, S * len_f), 20)
        draw_tapered_curve(draw, pts, 5, 2, (98, 92, 54), (118, 122, 64))
        for k in range(1, len(pts)):
            kt = k / (len(pts) - 1)
            bx, by = pts[k]
            for sign in (-1, 1):
                if rng.random() < 0.14:
                    continue
                ang = math.pi * 0.5 + sign * rng.uniform(0.32, 0.78)
                ln = lerp(74, 48, kt) * rng.uniform(0.82, 1.18)
                wd = ln * 0.24
                c_d = lerp_rgb((46, 78, 34), (60, 96, 42), kt)
                c_m = lerp_rgb((78, 118, 52), (106, 146, 68), kt)
                c_h = lerp_rgb((118, 156, 76), (154, 188, 102), kt)
                draw_ovate_leaf(draw, bx, by, ang, ln, wd, c_d, c_m, c_h, rng, serrated=False)
    return finalize_sprite(img, 512)


def make_fern_frond() -> Image.Image:
    rng = random.Random(202607)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Dichter, ueppiger gefaecherter Waldfarn-Wedel (Ziel 06): ueberlappende Fiederblaettchen fuer Alpha-Scissor
    rachis = sample_quad_bezier((S * 0.50, S * 0.97), (S * 0.52, S * 0.50), (S * 0.49, S * 0.04), 28)

    n_pairs = 23
    # 1. Schattierte Grundfieder-Schicht + dichte ueberlappende Fiederblaettchen (Pinnules)
    for i in range(n_pairs):
        t = (i + 0.65) / (n_pairs + 0.35)
        idx = int(clamp(t * (len(rachis) - 1), 1, len(rachis) - 2))
        rx, ry = rachis[idx]
        env = (math.sin(t * math.pi) ** 0.72) * (1.22 - 0.32 * t)
        pinna_len = S * 0.44 * env
        if pinna_len < 16:
            continue
        for sign in (-1, 1):
            base_ang = -math.pi * 0.5 + sign * lerp(1.34, 0.72, t) + rng.uniform(-0.03, 0.03)
            p0 = (rx, ry)
            p1 = (rx + math.cos(base_ang) * pinna_len * 0.52, ry + math.sin(base_ang) * pinna_len * 0.42 - pinna_len * 0.06)
            p2 = (rx + math.cos(base_ang) * pinna_len, ry + math.sin(base_ang) * pinna_len * 0.76 - pinna_len * 0.12)
            ppts = sample_quad_bezier(p0, p1, p2, 14)
            # Dichte Fiederblaettchen entlang jeder Pinna (ueberlappend, kein Skelett-Look!)
            sub_cnt = max(6, int(pinna_len / 14))
            for s in range(sub_cnt):
                st = (s + 0.30) / sub_cnt
                pi = int(clamp(st * (len(ppts) - 1), 0, len(ppts) - 2))
                sx, sy = ppts[pi]
                pa = math.atan2(ppts[pi + 1][1] - sy, ppts[pi + 1][0] - sx)
                lobe_len = lerp(42, 14, st ** 0.85) * clamp(env * 1.15, 0.52, 1.15)
                lobe_w = lobe_len * 0.60
                c_d = lerp_rgb((24, 58, 18), (44, 88, 28), t * 0.50 + st * 0.50)
                c_m = lerp_rgb((46, 94, 30), (86, 140, 44), t * 0.50 + st * 0.50)
                c_h = lerp_rgb((78, 134, 44), (132, 180, 66), t * 0.50 + st * 0.50)
                for lsign in (-1, 1):
                    la = pa + lsign * 0.82
                    draw_ovate_leaf(draw, sx, sy, la, lobe_len, lobe_w, c_d, c_m, c_h, rng, serrated=False)
            # Spitze der Pinna als abgerundetes Endblaettchen
            end_a = math.atan2(ppts[-1][1] - ppts[-2][1], ppts[-1][0] - ppts[-2][0])
            draw_ovate_leaf(draw, ppts[-2][0], ppts[-2][1], end_a, max(16, pinna_len * 0.14), max(10, pinna_len * 0.08), (38, 82, 26), (78, 132, 42), (124, 174, 62), rng)
            draw_tapered_curve(draw, ppts, 5.0, 1.6, (58, 88, 32), (104, 142, 50))
    # Hauptrippe obenauf fuer klare botanische Struktur
    draw_tapered_curve(draw, rachis, 11, 3, (52, 76, 30), (96, 136, 48))
    return finalize_sprite(img, 512)


def make_grass_blades() -> Image.Image:
    rng = random.Random(202608)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Dichte, geschwungene Wald-/Wiesengrashalme + schlanke gebogene Gras-Rispen (Ziel 06)
    blade_count = 78
    for i in range(blade_count):
        bx = lerp(S * 0.05, S * 0.95, i / (blade_count - 1)) + rng.uniform(-14, 14)
        h = rng.uniform(S * 0.34, S * 0.90)
        curve = rng.uniform(-135, 135)
        p0 = (bx, S * 0.99)
        p1 = (bx + curve * 0.36, S * 0.99 - h * 0.56)
        p2 = (bx + curve, S * 0.99 - h)
        pts = sample_quad_bezier(p0, p1, p2, 14)
        w0 = rng.uniform(8.5, 15.5)
        is_dry = rng.random() < 0.14
        c_bot = (30, 52, 20) if not is_dry else (66, 58, 30)
        c_top = (114, 152, 58) if not is_dry else (164, 146, 82)
        c_bot = jitter_rgb(c_bot, rng, 9)
        c_top = jitter_rgb(c_top, rng, 14)
        draw_tapered_curve(draw, pts, w0, 1.4, c_bot, c_top)
        # Natuerlich ueberhaengende feine Grasaehre entlang des Halms (keine Kugeln am Stock!)
        if h > S * 0.74 and rng.random() < 0.24:
            for k in range(1, 6):
                idx = max(4, len(pts) - 1 - k)
                sp = pts[idx]
                prev = pts[idx - 1]
                tang = math.atan2(sp[1] - prev[1], sp[0] - prev[0])
                for sgn in (-1, 1):
                    sa = tang + sgn * rng.uniform(0.24, 0.44)
                    gl_len = rng.uniform(18, 30) * (1.0 - k * 0.08)
                    draw_ovate_leaf(draw, sp[0], sp[1], sa, gl_len, gl_len * 0.30, (124, 118, 66), (174, 160, 96), (206, 192, 126), rng)
    return finalize_sprite(img, 512)


def draw_flower_petal(draw, fx, fy, angle, length, width, c_base, c_mid, c_tip, rng):
    ca, sa = math.cos(angle), math.sin(angle)
    px, py = -sa, ca
    n_pts = 14
    left_pts = []
    right_pts = []
    for i in range(n_pts + 1):
        t = i / n_pts
        env = math.sin(t * math.pi) ** 0.72 * (0.65 + 0.55 * t)
        w = width * 0.5 * env
        ax = fx + ca * (t * length)
        ay = fy + sa * (t * length)
        left_pts.append((ax + px * w, ay + py * w))
        right_pts.append((ax - px * w, ay - py * w))
    poly = left_pts + list(reversed(right_pts))
    c_m = jitter_rgb(c_mid, rng, 8)
    c_b = jitter_rgb(c_base, rng, 6)
    draw.polygon(poly, fill=(c_m[0], c_m[1], c_m[2], 255), outline=(c_b[0], c_b[1], c_b[2], 255))
    # Helle Bluetenspitze opak vorgemischt
    tip_pts = left_pts[5:] + list(reversed(right_pts[5:]))
    c_t = lerp_rgb(c_m, jitter_rgb(c_tip, rng, 6), 0.65)
    draw.polygon(tip_pts, fill=(c_t[0], c_t[1], c_t[2], 255))


def make_reeds_flowers() -> Image.Image:
    rng = random.Random(202609)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # Dichte Schilf- & Krauthalme + zarte weisse Buschwindroeschen & blau-violette Waldwildblumen (Ziel 03 & Ziel 06)
    for i in range(52):
        bx = lerp(S * 0.06, S * 0.94, i / 51.0) + rng.uniform(-16, 16)
        h = rng.uniform(S * 0.44, S * 0.92)
        lean = rng.uniform(-95, 95)
        pts = sample_quad_bezier((bx, S * 0.99), (bx + lean * 0.4, S * 0.99 - h * 0.55), (bx + lean, S * 0.99 - h), 12)
        draw_tapered_curve(draw, pts, rng.uniform(9, 15), 2.0, jitter_rgb((32, 60, 24), rng, 8), jitter_rgb((92, 132, 52), rng, 12))

    # Satte gruene Grundblaetter im unteren Bereich
    for _ in range(26):
        lx = rng.uniform(S * 0.12, S * 0.88)
        ly = rng.uniform(S * 0.58, S * 0.92)
        draw_ovate_leaf(draw, lx, ly, rng.uniform(-2.6, -0.5), rng.uniform(76, 124), rng.uniform(38, 62), (28, 64, 24), (56, 102, 38), (90, 138, 56), rng)

    # Botanische Wildblumen-Blueten mit mandelfoermigen Bluetenblaettern (Ziel 06)
    flower_specs = [
        (0.22, 0.34, "white", 38), (0.31, 0.44, "white", 32), (0.17, 0.48, "blue", 30),
        (0.45, 0.28, "white", 40), (0.55, 0.36, "blue", 34), (0.40, 0.46, "blue", 30),
        (0.69, 0.32, "white", 36), (0.78, 0.41, "blue", 34), (0.63, 0.50, "white", 30),
        (0.84, 0.50, "blue", 28), (0.33, 0.58, "white", 28), (0.56, 0.56, "white", 32),
    ]
    for fx_n, fy_n, kind, rad in flower_specs:
        fx, fy = fx_n * S, fy_n * S
        bx = fx + rng.uniform(-35, 35)
        st_pts = sample_quad_bezier((bx, S * 0.98), ((bx + fx) * 0.5, lerp(S * 0.98, fy, 0.52)), (fx, fy), 10)
        draw_tapered_curve(draw, st_pts, 6, 3, (44, 76, 30), (76, 114, 46))
        p_cnt = 5 if kind == "white" else 6
        rot0 = rng.uniform(0, math.tau)
        for p in range(p_cnt):
            a = rot0 + p * (math.tau / p_cnt) + rng.uniform(-0.08, 0.08)
            if kind == "white":
                draw_flower_petal(draw, fx, fy, a, rad * 1.18, rad * 0.62, (198, 206, 192), (236, 240, 232), (254, 254, 248), rng)
            else:
                draw_flower_petal(draw, fx, fy, a, rad * 1.14, rad * 0.56, (78, 94, 178), (118, 136, 222), (168, 184, 246), rng)
        rc = rad * 0.28
        center_c = (236, 198, 66) if kind == "white" else (228, 218, 132)
        draw.ellipse([fx - rc, fy - rc, fx + rc, fy + rc], fill=(center_c[0], center_c[1], center_c[2], 255), outline=(146, 118, 36, 255))
    return finalize_sprite(img, 512)


# --- Nahtlose 2D-Periodik-Noise fuer Birkenrinde & Schoenwetter-Wolken ---

def _hash_tile(ix: int, iy: int, px: int, py: int, seed: int) -> float:
    x = ix % px
    y = iy % py
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF) / float(0x1000000)


def tile_vnoise(u: float, v: float, px: int, py: int, seed: int) -> float:
    x = u * px
    y = v * py
    ix = int(math.floor(x))
    iy = int(math.floor(y))
    fx = x - ix
    fy = y - iy
    fx = fx * fx * (3.0 - 2.0 * fx)
    fy = fy * fy * (3.0 - 2.0 * fy)
    a = _hash_tile(ix, iy, px, py, seed)
    b = _hash_tile(ix + 1, iy, px, py, seed)
    c = _hash_tile(ix, iy + 1, px, py, seed)
    d = _hash_tile(ix + 1, iy + 1, px, py, seed)
    return lerp(lerp(a, b, fx), lerp(c, d, fx), fy)


def tile_fbm(u: float, v: float, px: int, py: int, octaves: int, seed: int, gain: float = 0.5) -> float:
    val = 0.0
    amp = 0.5
    norm = 0.0
    fx, fy = px, py
    for o in range(octaves):
        val += tile_vnoise(u, v, fx, fy, seed + o * 97) * amp
        norm += amp
        amp *= gain
        fx *= 2
        fy *= 2
    return val / max(norm, 1e-6)


def make_birch_bark_pbr(out_dir: str):
    """Nahtlose 512x512 weisse Birkenrinde mit dunklen Quer-Lentizellen (Diff, Normal, Rough)."""
    S = 512
    hmap = [[0.0] * S for _ in range(S)]
    diff_img = Image.new("RGB", (S, S))
    rough_img = Image.new("L", (S, S))
    dpx = diff_img.load()
    rpx = rough_img.load()

    for y in range(S):
        v = y / float(S)
        for x in range(S):
            u = x / float(S)
            # Horizontale papierartige Schichtung + leichte Rinden-Faerbung
            band = tile_fbm(u, v, 2, 16, 4, 3101, 0.55)
            peel = tile_fbm(u, v, 4, 32, 3, 3203, 0.5)
            grain = tile_fbm(u, v, 16, 64, 2, 3307, 0.5)
            # Horizontale dunkle Lentizellen-Striche (typisch Birke, Ziel 05)
            lent_raw = tile_fbm(u, v, 3, 44, 3, 3413, 0.52)
            lent_mask = clamp((lent_raw - 0.65) / 0.14, 0.0, 1.0)
            # Vereinzelte groessere dunkle Rinden-Augen / Astnarben
            knot_raw = tile_fbm(u, v, 4, 10, 3, 3517, 0.5)
            knot_mask = clamp((knot_raw - 0.74) / 0.09, 0.0, 1.0)

            white_c = lerp_rgb((208, 206, 198), (240, 238, 230), band * 0.65 + peel * 0.35)
            cream_c = lerp_rgb(white_c, (186, 174, 156), clamp((peel - 0.55) * 1.4, 0.0, 0.45))
            dark_l = lerp_rgb((36, 34, 34), (72, 66, 60), grain)
            col = lerp_rgb(cream_c, dark_l, clamp(lent_mask * 0.88 + knot_mask * 0.92, 0.0, 0.96))
            # Feine Mikro-Koernung
            g_mod = lerp(0.93, 1.05, grain)
            dpx[x, y] = (
                int(clamp(col[0] * g_mod, 0, 255)),
                int(clamp(col[1] * g_mod, 0, 255)),
                int(clamp(col[2] * g_mod, 0, 255)),
            )
            h_val = 0.65 + peel * 0.25 + grain * 0.12 - lent_mask * 0.45 - knot_mask * 0.60
            hmap[y][x] = h_val
            r_val = lerp(0.74, 0.94, clamp(0.4 + lent_mask * 0.4 + knot_mask * 0.5 + grain * 0.2, 0.0, 1.0))
            rpx[x, y] = int(clamp(r_val * 255.0, 0, 255))

    # Normal-Map aus Hoehenfeld
    nor_img = Image.new("RGB", (S, S))
    npx = nor_img.load()
    strength = 4.2
    for y in range(S):
        ym = (y - 1) % S
        yp = (y + 1) % S
        for x in range(S):
            xm = (x - 1) % S
            xp = (x + 1) % S
            dx = (hmap[y][xp] - hmap[y][xm]) * strength
            dy = (hmap[yp][x] - hmap[ym][x]) * strength
            nx, ny, nz = -dx, -dy, 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            npx[x, y] = (
                int(clamp((nx * inv * 0.5 + 0.5) * 255.0, 0, 255)),
                int(clamp((ny * inv * 0.5 + 0.5) * 255.0, 0, 255)),
                int(clamp((nz * inv * 0.5 + 0.5) * 255.0, 0, 255)),
            )

    os.makedirs(out_dir, exist_ok=True)
    diff_img.save(os.path.join(out_dir, "bark_birch_diff.jpg"), quality=92)
    nor_img.save(os.path.join(out_dir, "bark_birch_nor.jpg"), quality=92)
    rough_img.save(os.path.join(out_dir, "bark_birch_rough.jpg"), quality=90)


def make_clouds_fair(out_path: str):
    """512x512 (hochskaliert weich auf 1024x1024) nahtlose alpine Schoenwetter-Cumulus- & Cirrus-Baenke."""
    S = 512
    img = Image.new("RGBA", (S, S))
    px = img.load()
    for y in range(S):
        v = y / float(S)
        for x in range(S):
            u = x / float(S)
            # Domain-Warping fuer natuerliche, weitlaeufige Wolkenbaenke statt kleiner Punkte
            wx = (tile_fbm(u, v, 3, 3, 3, 4101, 0.5) - 0.5) * 0.22
            wy = (tile_fbm(u, v, 3, 3, 3, 4201, 0.5) - 0.5) * 0.22
            uu = (u + wx) % 1.0
            vv = (v + wy) % 1.0

            # Grosse Cumulus-Baenke + feine billowy Details + hohe Cirrus-Schleier
            macro = tile_fbm(uu, vv, 3, 3, 4, 4301, 0.52)
            billow = tile_fbm(uu, vv, 6, 6, 4, 4409, 0.50)
            cirrus = tile_fbm((u + 0.15) % 1.0, (v * 2.0) % 1.0, 4, 2, 3, 4513, 0.48)

            cum_raw = macro * 0.68 + billow * 0.32
            cum_a = clamp((cum_raw - 0.49) / 0.28, 0.0, 1.0)
            cum_a = cum_a * cum_a * (3.0 - 2.0 * cum_a)
            cir_a = clamp((cirrus - 0.58) / 0.28, 0.0, 1.0) * 0.34
            alpha = clamp(max(cum_a, cir_a), 0.0, 1.0)

            # Weiche Direktional-Schattierung innerhalb der Wolken (hell-cremig oben, sanft blaugrau unten)
            macro_l = tile_fbm((uu - 0.025) % 1.0, (vv - 0.025) % 1.0, 3, 3, 3, 4301, 0.52)
            lit = clamp(0.58 + (macro_l - macro) * 3.6 + (billow - 0.45) * 0.45, 0.0, 1.0)
            base_c = (186, 198, 214)
            top_c = (252, 250, 246)
            col = lerp_rgb(base_c, top_c, lit)
            px[x, y] = (col[0], col[1], col[2], int(round(alpha * 255.0)))

    big = img.resize((1024, 1024), Image.Resampling.BICUBIC)
    big.save(out_path, optimize=True)


def main():
    fol_dir = os.path.join(OUT_ROOT, "assets", "textures", "foliage")
    pbr_dir = os.path.join(OUT_ROOT, "assets", "textures", "pbr")
    sky_dir = os.path.join(OUT_ROOT, "assets", "textures", "sky")
    os.makedirs(fol_dir, exist_ok=True)
    os.makedirs(pbr_dir, exist_ok=True)
    os.makedirs(sky_dir, exist_ok=True)

    generators = [
        ("spruce_bough.png", make_spruce_bough),
        ("fir_bough.png", make_fir_bough),
        ("pine_bough.png", make_pine_bough),
        ("oak_leaves.png", make_oak_leaves),
        ("birch_leaves.png", make_birch_leaves),
        ("willow_fronds.png", make_willow_fronds),
        ("fern_frond.png", make_fern_frond),
        ("grass_blades.png", make_grass_blades),
        ("reeds_flowers.png", make_reeds_flowers),
    ]
    for fname, fn in generators:
        out_p = os.path.join(fol_dir, fname)
        im = fn()
        im.save(out_p, optimize=True)
        print(f"[TEX] {fname}: {im.size}")

    if not FOLIAGE_ONLY:
        make_birch_bark_pbr(pbr_dir)
        print("[TEX] bark_birch_{diff,nor,rough}.jpg: (512, 512)")

        make_clouds_fair(os.path.join(sky_dir, "clouds_fair.png"))
        print("[TEX] clouds_fair.png: (1024, 1024)")


if __name__ == "__main__":
    main()
