"""Blender 4.0 script for Umbrakar: Hollow (Etappe 1 & 2, polished).

Fixes from visual inspection:
1. Female template imports from /tmp/female_base_ba53d2e.glb (beardless female face texture!)
   while keeping our sculpted feminine body silhouette (narrower shoulders, slimmer arms,
   tapered waist, softer hips, 94.5% height) and replacing the oversized tan cap with a sleek,
   dark-brown close-fitting hair cap + articulated braid on mixamorig_Head.
2. All 5 new/fixed animations (Sitzen, Gruessen, Reden, Tragen, Laterne_Bedienen) are computed
   via WORLD/ARMATURE-space delta rotations relative to the ACTUAL Idle pose (frame 1), so NO
   arms twist behind the torso or clip inside the chest.
3. All 11 separate torso/clothing GLBs (teil_*.glb) are extracted directly from Mesh_0 vertex
   contours pushed outward along vertex normals (+0.015m..+0.028m, skirt flare where needed),
   so every garment hugs the shoulders/chest/waist cleanly instead of looking like a barrel.
   Zero body geometry inside any clothing GLB.

Run headless:
    blender --background --python tools/build_npc_templates_and_clothing.py
"""

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

REPO_ROOT = Path(__file__).resolve().parent.parent
MALE_SRC = Path("/tmp/male_base_ba53d2e.glb")
FEMALE_SRC = Path("/tmp/female_base_ba53d2e.glb")
MALE_OUT = REPO_ROOT / "assets" / "models" / "npcs" / "dorfbewohner_meshy_rig.glb"
FEMALE_OUT = REPO_ROOT / "assets" / "models" / "npcs" / "dorfbewohnerin_meshy_rig.glb"
CLOTH_DIR = REPO_ROOT / "assets" / "models" / "npc_clothing"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_mat(name: str, rgba, roughness: float = 0.80, metallic: float = 0.0, emission=None, em_str: float = 0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is None:
        bsdf = mat.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None and em_str > 0.0 and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = em_str
    return mat


def _find_armature():
    return next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)


def _find_body_mesh():
    cands = [o for o in bpy.data.objects if o.type == "MESH" and "Hair" not in o.name and "Icosphere" not in o.name and "Sphere" not in o.name]
    return max(cands, key=lambda o: len(o.data.vertices), default=None)


def _apply_world_delta_rot(arm, pb, world_axis_xyz, angle_deg: float) -> None:
    """Rotates pose bone around a WORLD-space axis relative to its current pose matrix."""
    q_delta = Quaternion(Vector(world_axis_xyz).normalized(), math.radians(angle_deg))
    m_world = arm.matrix_world @ pb.matrix
    loc, rot, sca = m_world.decompose()
    new_world = Matrix.LocRotScale(loc, q_delta @ rot, sca)
    pb.matrix = arm.matrix_world.inverted() @ new_world
    bpy.context.view_layer.update()


def _snapshot_idle_pose(arm) -> dict:
    idle_act = bpy.data.actions.get("Idle_SmartRigArmature") or bpy.data.actions.get("Idle")
    if arm.animation_data is None:
        arm.animation_data_create()
    if idle_act is not None:
        arm.animation_data.action = idle_act
        bpy.context.scene.frame_set(1)
        bpy.context.view_layer.update()
    snap = {}
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        snap[pb.name] = (pb.location.copy(), pb.rotation_quaternion.copy(), pb.scale.copy())
    return snap


def _restore_snapshot(arm, snap: dict) -> None:
    for bname, (loc, rot, sca) in snap.items():
        pb = arm.pose.bones.get(bname)
        if pb is not None:
            pb.rotation_mode = "QUATERNION"
            pb.location = loc.copy()
            pb.rotation_quaternion = rot.copy()
            pb.scale = sca.copy()
    bpy.context.view_layer.update()


def _replace_action(arm, name: str, frame_end: int):
    old = bpy.data.actions.get(name)
    if old is not None:
        bpy.data.actions.remove(old, do_unlink=True)
    act = bpy.data.actions.new(name=name)
    act.use_fake_user = True
    arm.animation_data.action = act
    bpy.context.scene.frame_start = 1
    bpy.context.scene.frame_end = frame_end
    return act


def _insert_all_keys(arm, bone_names, frame: int) -> None:
    for bname in bone_names:
        pb = arm.pose.bones.get(bname)
        if pb is not None:
            pb.keyframe_insert(data_path="location", frame=frame)
            pb.keyframe_insert(data_path="rotation_quaternion", frame=frame)


def add_and_fix_animations(arm) -> None:
    """Computes Sitzen, Gruessen, Reden, Tragen, Laterne_Bedienen using WORLD-space deltas
    from the real Idle pose! In Blender glTF import: +Z = UP, +X = Character Left, -Y = Front."""
    snap = _snapshot_idle_pose(arm)
    # Remove only the old Sitzen action so we replace it with our grounded version
    old_sit = bpy.data.actions.get("Sitzen_SmartRigArmature")
    if old_sit is not None:
        bpy.data.actions.remove(old_sit, do_unlink=True)

    p = "mixamorig:" if any(n.startswith("mixamorig:") for n in arm.pose.bones.keys()) else ("mixamorig_" if any(n.startswith("mixamorig_") for n in arm.pose.bones.keys()) else "")

    def b(short: str):
        return arm.pose.bones.get(p + short)

    def bn(short: str) -> str:
        return p + short

    # Determine facing direction (+X=right/left, -Y=front in Blender Z-up)
    used_bones = [bn(x) for x in [
        "Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
        "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot",
        "LeftArm", "RightArm", "LeftForeArm", "RightForeArm",
    ]]

    # Helper to apply a list of (bone_short, world_axis, deg) in hierarchical order
    def apply_deltas(ops):
        for short, axis, deg in ops:
            pb = b(short)
            if pb is not None and abs(deg) > 0.01:
                _apply_world_delta_rot(arm, pb, axis, deg)

    # 1) Sitzen: hips lowered onto bench top (-0.22m -> Hips.y ~0.73m, pelvis cleanly ON TOP of 0.48m bench),
    #    thighs horizontal FORWARD (-76° around Blender +X -> +Z in Godot!), calves down (+76°),
    #    arms resting calmly forward on lap.
    act_sit = _replace_action(arm, "Sitzen", 48)
    hips_pb = b("Hips")
    for frame, breath in [(1, 0.0), (24, 1.4), (48, 0.0)]:
        _restore_snapshot(arm, snap)
        bpy.context.scene.frame_set(frame)
        if hips_pb is not None:
            mw = arm.matrix_world @ hips_pb.matrix
            loc, rot, sca = mw.decompose()
            loc.z -= 0.22
            hips_pb.matrix = arm.matrix_world.inverted() @ Matrix.LocRotScale(loc, rot, sca)
            bpy.context.view_layer.update()
        apply_deltas([
            ("Spine", (1, 0, 0), 3.0),
            ("Spine1", (1, 0, 0), 2.0 + breath * 0.35),
            ("Head", (0, 0, 1), breath * 1.2),
            ("LeftUpLeg", (1, 0, 0), -76.0),
            ("RightUpLeg", (1, 0, 0), -76.0),
            ("LeftLeg", (1, 0, 0), 76.0),
            ("RightLeg", (1, 0, 0), 76.0),
            ("LeftArm", (1, 0, 0), 10.0),
            ("RightArm", (1, 0, 0), 10.0),
            ("LeftForeArm", (1, 0, 0), 14.0),
            ("RightForeArm", (1, 0, 0), 14.0),
        ])
        _insert_all_keys(arm, used_bones, frame)

    # 2) Gruessen: left arm stays calmly in Idle! Right arm lifts cleanly in front/out and waves beside head.
    act_greet = _replace_action(arm, "Gruessen", 40)
    for frame, wave, nod in [(1, -12.0, 0.0), (10, 14.0, -5.0), (20, -12.0, -2.0), (30, 12.0, 0.0), (40, -12.0, 0.0)]:
        _restore_snapshot(arm, snap)
        bpy.context.scene.frame_set(frame)
        apply_deltas([
            ("Head", (1, 0, 0), nod),
            ("RightArm", (0, 1, 0), -36.0),
            ("RightArm", (1, 0, 0), -20.0),
            ("RightForeArm", (0, 1, 0), -26.0 + wave),
        ])
        _insert_all_keys(arm, used_bones, frame)

    # 3) Reden: gentle conversational gestures in front of torso
    act_talk = _replace_action(arm, "Reden", 60)
    for frame, g1, g2, hy in [(1, 0.0, 0.0, 0.0), (16, 16.0, 6.0, 7.0), (32, 6.0, 18.0, -6.0), (46, 12.0, 10.0, 4.0), (60, 0.0, 0.0, 0.0)]:
        _restore_snapshot(arm, snap)
        bpy.context.scene.frame_set(frame)
        apply_deltas([
            ("Head", (0, 0, 1), hy),
            ("RightArm", (1, 0, 0), 18.0 + g1 * 0.6),
            ("RightForeArm", (1, 0, 0), -34.0 - g1),
            ("LeftArm", (1, 0, 0), 16.0 + g2 * 0.6),
            ("LeftForeArm", (1, 0, 0), -32.0 - g2),
        ])
        _insert_all_keys(arm, used_bones, frame)

    # 4) Tragen: both arms forward holding a crate at waist/chest height
    act_carry = _replace_action(arm, "Tragen", 32)
    for frame, step in [(1, 0.0), (8, 1.0), (16, 0.0), (24, -1.0), (32, 0.0)]:
        _restore_snapshot(arm, snap)
        bpy.context.scene.frame_set(frame)
        apply_deltas([
            ("Spine", (1, 0, 0), -4.0),
            ("RightArm", (1, 0, 0), 42.0),
            ("RightForeArm", (1, 0, 0), -38.0),
            ("LeftArm", (1, 0, 0), 42.0),
            ("LeftForeArm", (1, 0, 0), -38.0),
            ("LeftUpLeg", (1, 0, 0), 14.0 * step),
            ("RightUpLeg", (1, 0, 0), -14.0 * step),
        ])
        _insert_all_keys(arm, used_bones, frame)

    # 5) Laterne_Bedienen: right arm reaches forward and up toward lantern height
    act_lant = _replace_action(arm, "Laterne_Bedienen", 44)
    for frame, r in [(1, 0.0), (14, 1.0), (30, 1.0), (44, 0.0)]:
        _restore_snapshot(arm, snap)
        bpy.context.scene.frame_set(frame)
        apply_deltas([
            ("Head", (1, 0, 0), 14.0 * r),
            ("RightArm", (1, 0, 0), 92.0 * r),
            ("RightForeArm", (1, 0, 0), -20.0 * r),
        ])
        _insert_all_keys(arm, used_bones, frame)

    # Remove old Sitzen_SmartRigArmature and strip suffix from the other 16 kept actions
    for bad in ("Sitzen_SmartRigArmature",):
        b_act = bpy.data.actions.get(bad)
        if b_act is not None:
            bpy.data.actions.remove(b_act, do_unlink=True)
    for act in list(bpy.data.actions):
        if act.name.endswith("_SmartRigArmature"):
            clean = act.name[: -len("_SmartRigArmature")]
            if bpy.data.actions.get(clean) is None:
                act.name = clean

    # Push ALL 21 actions (16 kept + fixed Sitzen + 4 new) onto clean NLA tracks
    _restore_snapshot(arm, snap)
    arm.animation_data.action = None
    for tr in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(tr)
    for act in sorted(bpy.data.actions, key=lambda a: a.name):
        if act.name.endswith("_SmartRigArmature"):
            continue
        act.use_fake_user = True
        tr = arm.animation_data.nla_tracks.new()
        tr.name = act.name
        tr.strips.new(act.name, int(act.frame_range[0]), act)
    print(f"[ANIMS] Prepared {len(arm.animation_data.nla_tracks)} NLA tracks: {[t.name for t in arm.animation_data.nla_tracks]}")


def remove_beard_from_female_texture(body_obj) -> None:
    """Deterministically softens/replaces dark beard/stubble pixels inside the lower face UV
    region of the female base mesh albedo texture with the sampled clean forehead skin tone."""
    import numpy as np
    mesh = body_obj.data
    if not mesh.uv_layers:
        return
    uv_layer = mesh.uv_layers.active.data
    mat = body_obj.data.materials[0] if body_obj.data.materials else None
    if mat is None or not mat.use_nodes:
        return
    img = None
    for node in mat.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image is not None:
            if "Image_0" in node.image.name or node.image.size[0] >= 1024:
                img = node.image
                if "Image_0" in node.image.name:
                    break
    if img is None:
        return

    w, h = img.size[0], img.size[1]
    px = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))

    zs = [v.co.z for v in mesh.vertices]
    min_h, max_h = min(zs), max(zs)
    height = max(0.01, max_h - min_h)

    # Find UV pixels belonging to the lower face / jaw / chin and clean upper face skin
    upper_samples = []
    jaw_uvs = []
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            vi = mesh.loops[li].vertex_index
            v = mesh.vertices[vi]
            t = (v.co.z - min_h) / height
            if v.co.y < -0.025 and abs(v.co.x) < 0.09:
                u, vv = uv_layer[li].uv.x % 1.0, uv_layer[li].uv.y % 1.0
                ix = max(0, min(w - 1, int(u * w)))
                iy = max(0, min(h - 1, int(vv * h)))
                if 0.905 <= t <= 0.945:
                    rgb = px[iy, ix, :3]
                    lum = float(0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2])
                    if lum > 0.35 and rgb[0] > rgb[2] * 1.15:
                        upper_samples.append(rgb)
                elif 0.855 <= t <= 0.902:
                    jaw_uvs.append((ix, iy))

    if not upper_samples or not jaw_uvs:
        print("[FEMALE-TEX] Skipped beard clean (no UV samples)")
        return

    skin_rgb = np.median(np.array(upper_samples), axis=0)
    # Paint out dark hair/stubble pixels within a small radius around each jaw vertex UV
    r = 6
    changed = 0
    visited = set()
    for cx, cy in jaw_uvs:
        if (cx // 2, cy // 2) in visited:
            continue
        visited.add((cx // 2, cy // 2))
        x0, x1 = max(0, cx - r), min(w, cx + r + 1)
        y0, y1 = max(0, cy - r), min(h, cy + r + 1)
        patch = px[y0:y1, x0:x1, :3]
        lum = 0.299 * patch[:, :, 0] + 0.587 * patch[:, :, 1] + 0.114 * patch[:, :, 2]
        mask = lum < 0.42
        if np.any(mask):
            # Smoothly blend dark beard/stubble toward clean feminine skin tone
            patch[mask] = patch[mask] * 0.12 + skin_rgb * 0.88
            px[y0:y1, x0:x1, :3] = patch
            changed += int(np.sum(mask))

    img.pixels.foreach_set(px.ravel())
    img.pack()
    print(f"[FEMALE-TEX] Cleaned {changed} beard/stubble pixels toward skin RGB={skin_rgb.round(3)}")


def sculpt_distinct_female_mesh(arm, body_obj) -> None:
    """Shapes natural feminine proportions on the female base mesh without distorting hands,
    removes beard stubble from the face texture, and creates a sleek dark-brown braid."""
    remove_beard_from_female_texture(body_obj)
    mesh = body_obj.data
    zs = [v.co.z for v in mesh.vertices]
    min_h, max_h = min(zs), max(zs)
    height = max(0.01, max_h - min_h)

    def smooth(t: float) -> float:
        t = max(0.0, min(1.0, t))
        return t * t * (3.0 - 2.0 * t)

    def bell(t: float, c: float, w: float) -> float:
        d = (t - c) / max(0.001, w)
        return math.exp(-d * d)

    for v in mesh.vertices:
        x, y, z = v.co.x, v.co.y, v.co.z
        t = (z - min_h) / height
        z_new = min_h + (z - min_h) * 0.945
        # Keep hands/wrists/forearms completely natural (no splay!)
        if abs(x) > 0.21:
            v.co = Vector((x, y, z_new))
            continue
        w_sh = bell(t, 0.80, 0.068)
        w_wa = bell(t, 0.625, 0.068)
        w_hp = bell(t, 0.52, 0.068)
        w_bu = bell(t, 0.735, 0.055) * smooth(1.0 - abs(x) / 0.16)
        w_jw = bell(t, 0.90, 0.034)
        sx = 1.0 - 0.11 * w_sh - 0.12 * w_wa + 0.08 * w_hp - 0.07 * w_jw
        sy = 1.0 - 0.08 * w_wa + 0.07 * w_hp - 0.05 * w_jw
        x_new = x * sx
        y_new = y * sy
        if y < -0.01 and w_bu > 0.01:
            y_new -= 0.032 * w_bu
        v.co = Vector((x_new, y_new, z_new))
    mesh.update()

    # Replace any previous hair mesh with clean close-fitting dark-brown hair cap + braided tail
    for obj in list(bpy.data.objects):
        if "Hair" in obj.name or obj.name == "Sphere":
            bpy.data.objects.remove(obj, do_unlink=True)

    hb_name = "mixamorig:Head" if "mixamorig:Head" in arm.data.bones else ("mixamorig_Head" if "mixamorig_Head" in arm.data.bones else None)
    if hb_name is not None:
        hb = arm.data.bones[hb_name]
        hc = (arm.matrix_world @ hb.head_local).lerp(arm.matrix_world @ hb.tail_local, 0.52)
        hair_mat = make_pbr_mat("FemaleHairDarkBrown", (0.12, 0.065, 0.032, 1.0), roughness=0.72)

        parts = []
        # Close-fitting back/crown hair cap (leaves face cleanly visible!)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.106, location=hc + Vector((0.0, 0.036, 0.012)))
        cap = bpy.context.active_object
        cap.scale = (0.94, 0.92, 0.96)
        bpy.ops.object.transform_apply(scale=True)
        parts.append(cap)

        # Articulated braid trailing down the back
        for bi in range(5):
            r = 0.036 - bi * 0.0045
            bz = hc.z - 0.04 - bi * 0.062
            by = hc.y + 0.118 + bi * 0.010
            bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=r, location=(hc.x, by, bz))
            seg = bpy.context.active_object
            seg.scale = (0.92, 0.85, 1.25)
            bpy.ops.object.transform_apply(scale=True)
            parts.append(seg)

        bpy.ops.object.select_all(action="DESELECT")
        for po in parts:
            po.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        hair = parts[0]
        hair.name = "FemaleLongHairMesh"
        hair.data.materials.clear()
        hair.data.materials.append(hair_mat)
        for poly in hair.data.polygons:
            poly.use_smooth = True
        hair.parent = arm
        mod = hair.modifiers.new(name="Armature", type="ARMATURE")
        mod.object = arm
        vg = hair.vertex_groups.new(name=hb_name)
        vg.add([v.index for v in hair.data.vertices], 1.0, "REPLACE")


def export_glb(path: Path, only_selected: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        use_selection=only_selected,
        export_apply=False,
        export_yup=True,
        export_materials="EXPORT",
        export_animations=not only_selected,
        export_animation_mode="ACTIONS",
        export_nla_strips=not only_selected,
        export_force_sampling=True,
        export_skins=not only_selected,
        export_morph=False,
        export_normals=True,
        export_texcoords=True,
    )
    print(f"[EXPORTED] {path.relative_to(REPO_ROOT)} ({path.stat().st_size} B)")


def extract_contour_garment(body_obj, out_name: str, rgba, z_min: float, z_max: float,
                            push: float = 0.016, flare_z_max: float = 0.0, flare_amt: float = 0.0,
                            front_only: bool = False, x_abs_max: float = 0.24,
                            roughness: float = 0.82, metallic: float = 0.0,
                            accent_rgba=None, accent_z_min: float = 0.0, accent_z_max: float = 0.0):
    """Slices a garment directly from the real body mesh contours (NO boxy cylinders!),
    pushes vertices outward along normals, centers vertically around torso height (~1.24m),
    and exports as a standalone clothing GLB with zero body geometry left over."""
    # Duplicate body mesh
    dup = body_obj.copy()
    dup.data = body_obj.data.copy()
    dup.modifiers.clear()
    dup.vertex_groups.clear()
    dup.parent = None
    bpy.context.collection.objects.link(dup)

    # Trim vertices to garment region using bmesh
    bm = bmesh.new()
    bm.from_mesh(dup.data)
    bm.verts.ensure_lookup_table()
    bm.normal_update()

    to_del = []
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        keep = (z_min <= z <= z_max) and (abs(x) <= x_abs_max)
        if front_only and y > 0.02:
            keep = False
        if not keep:
            to_del.append(v)

    bmesh.ops.delete(bm, geom=to_del, context="VERTS")
    bm.normal_update()

    # Push outward along smooth normal + optional skirt flare
    for v in bm.verts:
        n = v.normal
        if n.length_squared < 1e-6:
            n = Vector((v.co.x, v.co.y, 0.0)).normalized()
        extra = 0.0
        if flare_amt > 0.0 and v.co.z < flare_z_max:
            t = max(0.0, min(1.0, (flare_z_max - v.co.z) / max(0.01, flare_z_max - z_min)))
            extra = flare_amt * t
        v.co += n * (push + extra)
        # Re-center around torso BoneAttachment origin (local y=0 at z=1.24m in Blender Z-up)
        v.co.z -= 1.24

    bm.to_mesh(dup.data)
    bm.free()

    # Assign clean PBR garment material + optional trim band
    dup.data.materials.clear()
    m_main = make_pbr_mat(f"{out_name}_Main", rgba, roughness=roughness, metallic=metallic)
    dup.data.materials.append(m_main)
    if accent_rgba is not None:
        m_acc = make_pbr_mat(f"{out_name}_Accent", accent_rgba, roughness=0.55, metallic=0.25 if metallic == 0.0 else 0.7)
        dup.data.materials.append(m_acc)
        for poly in dup.data.polygons:
            cz = poly.center.z + 1.24
            if accent_z_min <= cz <= accent_z_max:
                poly.material_index = 1
    for poly in dup.data.polygons:
        poly.use_smooth = True

    dup.name = out_name
    bpy.ops.object.select_all(action="DESELECT")
    dup.select_set(True)
    bpy.context.view_layer.objects.active = dup
    export_glb(CLOTH_DIR / f"{out_name}.glb", only_selected=True)
    bpy.data.objects.remove(dup, do_unlink=True)


def build_base_templates_and_garments() -> None:
    # 1) Male base template + fixed Sitzen & 4 new animations
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(MALE_SRC))
    arm = _find_armature()
    if arm is None:
        raise RuntimeError("No armature in male source GLB")
    add_and_fix_animations(arm)
    export_glb(MALE_OUT, only_selected=False)

    # Extract body-hugging separate clothing GLBs from REAL male body contour
    body = _find_body_mesh()
    def C(r, g, b):
        return (r, g, b, 1.0)

    extract_contour_garment(body, "teil_gewand_lang", C(0.11, 0.28, 0.56), 0.34, 1.56, push=0.022, flare_z_max=1.02, flare_amt=0.095, accent_rgba=C(0.84, 0.66, 0.22), accent_z_min=1.42, accent_z_max=1.52)
    extract_contour_garment(body, "teil_mantel_festlich", C(0.06, 0.14, 0.28), 0.52, 1.56, push=0.024, flare_z_max=1.02, flare_amt=0.065, accent_rgba=C(0.86, 0.68, 0.24), accent_z_min=1.34, accent_z_max=1.50)
    extract_contour_garment(body, "teil_weste_haendler", C(0.32, 0.20, 0.11), 0.94, 1.52, push=0.018, x_abs_max=0.21, accent_rgba=C(0.14, 0.36, 0.62), accent_z_min=1.00, accent_z_max=1.08)
    extract_contour_garment(body, "teil_brustpanzer_wache", C(0.56, 0.62, 0.70), 0.96, 1.56, push=0.024, x_abs_max=0.28, roughness=0.32, metallic=0.88, accent_rgba=C(0.11, 0.38, 0.72), accent_z_min=0.98, accent_z_max=1.10)
    extract_contour_garment(body, "teil_lederschuerze_schmied", C(0.24, 0.14, 0.08), 0.56, 1.46, push=0.020, front_only=True, x_abs_max=0.19, roughness=0.86)
    extract_contour_garment(body, "teil_schuerze_hell_metzger", C(0.88, 0.84, 0.76), 0.58, 1.46, push=0.020, front_only=True, x_abs_max=0.19, roughness=0.88)
    extract_contour_garment(body, "teil_hemd_bauer", C(0.52, 0.44, 0.32), 0.92, 1.52, push=0.015, x_abs_max=0.24)
    extract_contour_garment(body, "teil_kutte_prediger", C(0.50, 0.45, 0.37), 0.32, 1.55, push=0.020, flare_z_max=1.00, flare_amt=0.085, accent_rgba=C(0.18, 0.42, 0.72), accent_z_min=1.00, accent_z_max=1.08)

    # 2) Female base template (from beardless female texture!) + same animations + sculpted feminine contour
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(FEMALE_SRC))
    arm_f = _find_armature()
    body_f = _find_body_mesh()
    if arm_f is None or body_f is None:
        raise RuntimeError("Missing armature or body mesh in female source GLB")
    add_and_fix_animations(arm_f)
    sculpt_distinct_female_mesh(arm_f, body_f)
    export_glb(FEMALE_OUT, only_selected=False)

    # Extract body-hugging female garments directly from sculpted female contour
    extract_contour_garment(body_f, "teil_kleid_hexe", C(0.22, 0.11, 0.28), 0.34, 1.48, push=0.020, flare_z_max=0.98, flare_amt=0.105, accent_rgba=C(0.16, 0.58, 0.42), accent_z_min=0.95, accent_z_max=1.04)
    extract_contour_garment(body_f, "teil_bluse_schuerze_baeuerin", C(0.48, 0.24, 0.16), 0.42, 1.46, push=0.018, flare_z_max=0.98, flare_amt=0.095, accent_rgba=C(0.86, 0.80, 0.68), accent_z_min=1.10, accent_z_max=1.46)
    extract_contour_garment(body_f, "teil_jacke_laterne", C(0.11, 0.39, 0.72), 0.86, 1.48, push=0.020, x_abs_max=0.23, roughness=0.72, accent_rgba=C(0.84, 0.66, 0.24), accent_z_min=0.98, accent_z_max=1.04)


if __name__ == "__main__":
    build_base_templates_and_garments()
    print("[DONE] Rebuilt beardless female template, fixed animation axes, and contour-hugging garments.")
