#!/usr/bin/env python3
"""
Verlustfreie Schnauzen-/Silhouetten-Verfeinerung fuer Nutztiere (Etappe 3).
Rundet uebermaessig lang/spitz zulaufende Schnauzenspitzen bei schaf_weiblich,
kuh_weiblich, kuh_bulle und schwein_sau behutsam nach (glatte C1-Smoothstep-
Verformung ausschliesslich auf Head/Jaw-Vertices), ohne Bones (27), Skin-Weights,
UVs, PBR-Texturen oder Animationen zu veraendern.
"""
import json
import os
import struct
import sys

TARGETS = {
    "schaf_weiblich.glb": {
        "z_start": 0.70,
        "z_end": 0.88,
        "z_compress": 0.16,  # verkuerzt die gestreckte Schnauze um 16 %
        "x_widen": 0.18,     # rundet die schmale Schnauzenspitze sanft ab
        "y_widen": 0.12,
        "y_center": 0.77,
    },
    "kuh_weiblich.glb": {
        "z_start": 1.40,
        "z_end": 1.68,
        "z_compress": 0.11,  # kompaktere Rinder-Schnauze
        "x_widen": 0.18,     # breiteres, natuerliches Flotzmaul
        "y_widen": 0.08,
        "y_center": 1.13,
    },
    "kuh_bulle.glb": {
        "z_start": 1.52,
        "z_end": 1.74,
        "z_compress": 0.08,
        "x_widen": 0.15,     # kraeftigeres Bullen-Maul
        "y_widen": 0.06,
        "y_center": 1.18,
    },
    "schwein_sau.glb": {
        "z_start": 0.79,
        "z_end": 0.98,
        "z_compress": 0.14,  # weniger roehrenfoermige Schweineschnauze
        "x_widen": 0.10,
        "y_widen": 0.06,
        "y_center": 0.51,
    },
}


def smoothstep(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def refine_glb(path: str, cfg: dict) -> dict:
    with open(path, "rb") as f:
        header = f.read(12)
        magic, version, total_len = struct.unpack("<4sII", header)
        assert magic == b"glTF" and version == 2
        json_len, json_type = struct.unpack("<II", f.read(8))
        assert json_type == 0x4E4F534A
        j = json.loads(f.read(json_len).decode("utf-8"))
        bin_len, bin_type = struct.unpack("<II", f.read(8))
        assert bin_type == 0x004E4942
        bin_buf = bytearray(f.read(bin_len))

    # Idempotenz-Marker im asset.extras pruefen
    extras = j.setdefault("asset", {}).setdefault("extras", {})
    if extras.get("umbrakar_etappe3_snout_refined") is True:
        return {"skipped": True, "modified_verts": 0}

    nodes = j.get("nodes", [])
    skins = j.get("skins", [])
    joint_names = {
        idx: nodes[nidx].get("name", "")
        for s in skins
        for idx, nidx in enumerate(s.get("joints", []))
    }
    bvs = j["bufferViews"]
    accs = j["accessors"]

    z0 = cfg["z_start"]
    z1 = cfg["z_end"]
    z_span = max(1e-5, z1 - z0)
    z_comp = cfg["z_compress"]
    x_wid = cfg["x_widen"]
    y_wid = cfg["y_widen"]
    y_mid = cfg["y_center"]

    modified = 0
    touched_pos_accs = set()
    for mesh in j.get("meshes", []):
        for prim in mesh.get("primitives", []):
            attrs = prim.get("attributes", {})
            if "POSITION" not in attrs or "JOINTS_0" not in attrs or "WEIGHTS_0" not in attrs:
                continue
            pa_idx = attrs["POSITION"]
            pa = accs[pa_idx]
            if pa.get("componentType") != 5126 or pa_idx in touched_pos_accs:
                continue
            touched_pos_accs.add(pa_idx)
            ja = accs[attrs["JOINTS_0"]]
            wa = accs[attrs["WEIGHTS_0"]]
            pbv = bvs[pa["bufferView"]]
            jbv = bvs[ja["bufferView"]]
            wbv = bvs[wa["bufferView"]]
            poff = pbv.get("byteOffset", 0) + pa.get("byteOffset", 0)
            joff = jbv.get("byteOffset", 0) + ja.get("byteOffset", 0)
            woff = wbv.get("byteOffset", 0) + wa.get("byteOffset", 0)
            jfmt = "<4B" if ja["componentType"] == 5121 else "<4H"
            jstride = 4 if ja["componentType"] == 5121 else 8

            mn = [1e9, 1e9, 1e9]
            mx = [-1e9, -1e9, -1e9]
            for i in range(pa["count"]):
                x, y, z = struct.unpack_from("<3f", bin_buf, poff + i * 12)
                js = struct.unpack_from(jfmt, bin_buf, joff + i * jstride)
                ws = struct.unpack_from("<4f", bin_buf, woff + i * 16)
                hw = sum(w for jid, w in zip(js, ws) if joint_names.get(jid, "") in ("Head", "Jaw"))
                if hw > 0.35 and z > z0:
                    u = smoothstep((z - z0) / z_span)
                    # Sanfte Verkuerzung in Z + Rundung/Verbreiterung der Schnauzenspitze
                    z_new = z - (z - z0) * z_comp * u
                    x_new = x * (1.0 + x_wid * u)
                    y_new = y_mid + (y - y_mid) * (1.0 + y_wid * u)
                    x, y, z = x_new, y_new, z_new
                    struct.pack_into("<3f", bin_buf, poff + i * 12, x, y, z)
                    modified += 1
                mn[0] = min(mn[0], x); mn[1] = min(mn[1], y); mn[2] = min(mn[2], z)
                mx[0] = max(mx[0], x); mx[1] = max(mx[1], y); mx[2] = max(mx[2], z)
            pa["min"] = [round(v, 6) for v in mn]
            pa["max"] = [round(v, 6) for v in mx]

    extras["umbrakar_etappe3_snout_refined"] = True
    json_bytes = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "
    while len(bin_buf) % 4 != 0:
        bin_buf += b"\x00"

    new_total = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    tmp_path = path + ".tmp"
    with open(tmp_path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, new_total))
        f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
        f.write(json_bytes)
        f.write(struct.pack("<II", len(bin_buf), 0x004E4942))
        f.write(bin_buf)
    os.replace(tmp_path, path)
    return {"skipped": False, "modified_verts": modified}


def main() -> int:
    base = os.path.join("assets", "models", "fauna", "01_nutztiere")
    for fname, cfg in TARGETS.items():
        fpath = os.path.join(base, fname)
        res = refine_glb(fpath, cfg)
        print(f"[REFINE] {fname}: {res}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
