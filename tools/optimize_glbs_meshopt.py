#!/usr/bin/env python3
"""Optimize static non-skinned Umbrakar GLB assets using meshoptimizer (gltfpack).

Skips any GLB containing skins or animations so rigged characters/NPCs/fauna
remain untouched. Runs gltfpack with -noq -kn -km -ke so modular snap vertices,
node names, material names, and extras are preserved with zero extensions
required on Godot 4.8 Standard (Linux & Windows).
"""

import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

TARGET_DIRS = [
    "assets/models/modular_buildings",
    "assets/models/props",
    "assets/models/rocks",
    "assets/models/structures",
    "assets/models/buildings",
]


def read_glb_json(path: Path) -> dict:
    with path.open("rb") as f:
        header = f.read(12)
        if len(header) < 12:
            raise ValueError(f"Invalid GLB header: {path}")
        magic, _version, _length = struct.unpack("<4sII", header)
        if magic != b"glTF":
            raise ValueError(f"Not a GLB file: {path}")
        chunk_len, chunk_type = struct.unpack("<II", f.read(8))
        if chunk_type != 0x4E4F534A:  # JSON
            raise ValueError(f"First GLB chunk is not JSON: {path}")
        raw = f.read(chunk_len)
    return json.loads(raw.decode("utf-8"))


def main() -> int:
    gltfpack = os.environ.get("GLTFPACK_BIN", "/tmp/meshopt/gltfpack")
    if not shutil.which(gltfpack) and not Path(gltfpack).is_file():
        print(f"ERROR: gltfpack binary not found at {gltfpack}", file=sys.stderr)
        return 1

    repo_root = Path(__file__).resolve().parent.parent
    total_before = 0
    total_after = 0
    total_files = 0
    optimized = 0
    skipped_rigged = 0
    skipped_larger = 0
    skipped_mismatch = 0
    failed = 0

    with tempfile.TemporaryDirectory(prefix="umbrakar_meshopt_") as tmpdir:
        tmp_out = Path(tmpdir) / "out.glb"
        for rel_dir in TARGET_DIRS:
            d = repo_root / rel_dir
            if not d.is_dir():
                continue
            for glb in sorted(d.glob("*.glb")):
                total_files += 1
                in_size = glb.stat().st_size
                total_before += in_size

                try:
                    src_json = read_glb_json(glb)
                except Exception as exc:
                    print(f"[FAIL-READ] {glb.relative_to(repo_root)}: {exc}")
                    total_after += in_size
                    failed += 1
                    continue

                if src_json.get("skins") or src_json.get("animations"):
                    print(f"[SKIP-ANIM] {glb.relative_to(repo_root)}")
                    total_after += in_size
                    skipped_rigged += 1
                    continue

                src_mats = {
                    m["name"] for m in src_json.get("materials", []) if m.get("name")
                }
                src_nodes = {
                    n["name"] for n in src_json.get("nodes", []) if n.get("name")
                }

                if tmp_out.exists():
                    tmp_out.unlink()

                proc = subprocess.run(
                    [gltfpack, "-i", str(glb), "-o", str(tmp_out), "-noq", "-kn", "-km", "-ke"],
                    capture_output=True,
                    text=True,
                )
                if proc.returncode != 0 or not tmp_out.is_file():
                    print(f"[FAIL-PACK] {glb.relative_to(repo_root)}: rc={proc.returncode} {proc.stderr.strip()}")
                    total_after += in_size
                    failed += 1
                    continue

                try:
                    out_json = read_glb_json(tmp_out)
                except Exception as exc:
                    print(f"[FAIL-VERIFY] {glb.relative_to(repo_root)}: {exc}")
                    total_after += in_size
                    failed += 1
                    continue

                out_mats = {
                    m["name"] for m in out_json.get("materials", []) if m.get("name")
                }
                out_nodes = {
                    n["name"] for n in out_json.get("nodes", []) if n.get("name")
                }
                missing_mats = src_mats - out_mats
                missing_nodes = src_nodes - out_nodes
                if missing_mats or missing_nodes:
                    print(
                        f"[SKIP-META] {glb.relative_to(repo_root)}: "
                        f"missing_mats={sorted(missing_mats)} missing_nodes={sorted(missing_nodes)}"
                    )
                    total_after += in_size
                    skipped_mismatch += 1
                    continue

                out_size = tmp_out.stat().st_size
                if out_size <= in_size:
                    shutil.copy2(tmp_out, glb)
                    total_after += out_size
                    optimized += 1
                    delta = in_size - out_size
                    pct = (100.0 * delta / in_size) if in_size else 0.0
                    print(f"[OPT] {glb.relative_to(repo_root)}: {in_size} -> {out_size} (-{delta} B, -{pct:.1f}%)")
                else:
                    total_after += in_size
                    skipped_larger += 1
                    print(f"[SKIP-SIZE] {glb.relative_to(repo_root)}: {in_size} -> {out_size} (kept original)")

    saved = total_before - total_after
    pct_total = (100.0 * saved / total_before) if total_before else 0.0
    print(
        f"\nSummary: files={total_files} optimized={optimized} skipped_rigged={skipped_rigged} "
        f"skipped_size={skipped_larger} skipped_meta={skipped_mismatch} failed={failed}"
    )
    print(
        f"Total bytes: {total_before} -> {total_after} "
        f"(saved {saved} B / {saved / (1024 * 1024):.2f} MiB, -{pct_total:.2f}%)"
    )
    return 0 if failed == 0 else 2


if __name__ == "__main__":
    raise SystemExit(main())
