import mmap
import sys


def main() -> int:
    if len(sys.argv) != 4:
        print("Usage: verify_exe.py <exe_path> <full_ver> <short_sha>")
        return 1
    exe_path, full_ver, short_sha = sys.argv[1], sys.argv[2], sys.argv[3]
    required = [
        b"scenes/world/WorldScene.tscn.remap",
        b"scripts/world/HollowMaterials.gdc",
        b"scripts/autoload/AutoUpdater.gdc",
        b"scripts/ui/UpdateDialog.gdc",
        b"scripts/world/SmoothChunkMesher.gdc",
        b"scripts/world/FluidFlowSystem.gdc",
        b"build_info.json",
        b"underground_layers.json",
        full_ver.encode("utf-8"),
        short_sha.encode("utf-8"),
    ]
    forbidden = [b"Folgt in Phase 2"]
    with open(exe_path, "rb") as f:
        with mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ) as mm:
            for token in required:
                if mm.find(token) == -1:
                    print(f"MISSING: {token!r}")
                    return 2
            for token in forbidden:
                if mm.find(token) != -1:
                    print(f"FORBIDDEN_FOUND: {token!r}")
                    return 3
    print(f"Export-Verifikation OK: {full_ver} ({short_sha}) und alle Pflicht-Dateien enthalten.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
