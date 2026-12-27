#!/usr/bin/env python3
"""Generate 8 UV-mapped PBR .glb assets for Umbrakar v0.50.0 via Blender 4.0.2.

Outputs:
  assets/models/props/dorf_laterne.glb
  assets/models/props/dorf_bank.glb
  assets/models/props/dorf_wegweiser.glb
  assets/models/props/dorf_zaun_blumen.glb
  assets/models/props/hafen_netzgestell.glb
  assets/models/props/hafen_kisten_faesser.glb
  assets/models/props/hafen_unterstand.glb
  assets/models/npcs/bewohner_dorf.glb  (rigged, Idle/Walk/Wave, faces +Z in Godot)

Run:
  /usr/bin/blender --background --python tools/build_v050_village_harbor_glbs.py
"""
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = "/home/antigravity/erikgoersch0401-design/Umbrakar"
PROPS_DIR = os.path.join(ROOT, "assets/models/props")
NPCS_DIR = os.path.join(ROOT, "assets/models/npcs")
BLD_TEX = os.path.join(ROOT, "assets/models/buildings")
STR_TEX = os.path.join(ROOT, "assets/models/structures")
PBR_TEX = os.path.join(ROOT, "assets/textures/pbr")

os.makedirs(PROPS_DIR, exist_ok=True)
os.makedirs(NPCS_DIR, exist_ok=True)

_IMG_CACHE = {}


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _IMG_CACHE.clear()


def load_img(path, colorspace="sRGB"):
    key = (path, colorspace)
    if key in _IMG_CACHE:
        return _IMG_CACHE[key]
    if not os.path.exists(path):
        print(f"WARN missing texture: {path}")
        return None
    img = bpy.data.images.load(path, check_existing=True)
    try:
        img.colorspace_settings.name = colorspace
    except Exception:
        pass
    try:
        img.pack()
    except Exception:
        pass
    _IMG_CACHE[key] = img
    return img


def make_tex_mat(
    name,
    diff_path=None,
    nor_path=None,
    rough_path=None,
    emis_path=None,
    base_color=(1.0, 1.0, 1.0, 1.0),
    roughness=0.85,
    metallic=0.0,
    emis_color=(0.0, 0.0, 0.0, 1.0),
    emis_strength=0.0,
    uv_scale=(1.0, 1.0, 1.0),
    normal_strength=0.9,
):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (600, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (260, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    bsdf.inputs["Base Color"].default_value = base_color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic

    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    tex_coord.location = (-760, 0)
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.location = (-560, 0)
    mapping.inputs["Scale"].default_value = uv_scale
    nt.links.new(tex_coord.outputs["UV"], mapping.inputs["Vector"])

    if diff_path:
        img = load_img(diff_path, "sRGB")
        if img:
            ti = nt.nodes.new("ShaderNodeTexImage")
            ti.location = (-280, 260)
            ti.image = img
            nt.links.new(mapping.outputs["Vector"], ti.inputs["Vector"])
            if base_color != (1.0, 1.0, 1.0, 1.0):
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MULTIPLY"
                mix.inputs["Factor"].default_value = 1.0
                mix.inputs[7].default_value = base_color
                mix.location = (10, 260)
                nt.links.new(ti.outputs["Color"], mix.inputs[6])
                nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
            else:
                nt.links.new(ti.outputs["Color"], bsdf.inputs["Base Color"])

    if rough_path:
        img = load_img(rough_path, "Non-Color")
        if img:
            tr = nt.nodes.new("ShaderNodeTexImage")
            tr.location = (-280, -20)
            tr.image = img
            nt.links.new(mapping.outputs["Vector"], tr.inputs["Vector"])
            nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])

    if nor_path:
        img = load_img(nor_path, "Non-Color")
        if img:
            tn = nt.nodes.new("ShaderNodeTexImage")
            tn.location = (-280, -300)
            tn.image = img
            nt.links.new(mapping.outputs["Vector"], tn.inputs["Vector"])
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nm.location = (20, -260)
            nm.inputs["Strength"].default_value = normal_strength
            nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

    if emis_strength > 0.0:
        bsdf.inputs["Emission Strength"].default_value = emis_strength
        if emis_path:
            img = load_img(emis_path, "sRGB")
            if img:
                te = nt.nodes.new("ShaderNodeTexImage")
                te.location = (-280, -560)
                te.image = img
                nt.links.new(mapping.outputs["Vector"], te.inputs["Vector"])
                nt.links.new(te.outputs["Color"], bsdf.inputs["Emission Color"])
        else:
            bsdf.inputs["Emission Color"].default_value = emis_color

    return mat


def box_uv_object(obj, scale=1.0):
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_layer].uv = (co.x * scale, co.y * scale)
            elif ax >= ay:
                loop[uv_layer].uv = (co.y * scale, co.z * scale)
            else:
                loop[uv_layer].uv = (co.x * scale, co.z * scale)
    bm.to_mesh(mesh)
    bm.free()


def add_part_box(name, size, loc, mat, rot_euler=(0.0, 0.0, 0.0), bevel=0.0, uv_scale=0.8):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot_euler, "XYZ")
    obj.data.materials.append(mat)
    box_uv_object(obj, uv_scale)
    return obj


def add_part_cyl(name, r_top, r_bot, height, loc, mat, segs=12, rot_euler=(0.0, 0.0, 0.0), uv_scale=0.8, smooth=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r_bot, radius2=r_top, depth=height)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot_euler, "XYZ")
    obj.data.materials.append(mat)
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    box_uv_object(obj, uv_scale)
    return obj


def add_part_sphere(name, radii, loc, mat, segs=14, rings=10, rot_euler=(0.0, 0.0, 0.0), smooth=True):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    bmesh.ops.scale(bm, vec=Vector(radii), verts=bm.verts)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot_euler, "XYZ")
    obj.data.materials.append(mat)
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    box_uv_object(obj, 1.5)
    return obj


def add_beam_between(name, p0, p1, thickness, mat, bevel=0.008):
    v0 = Vector(p0)
    v1 = Vector(p1)
    diff = v1 - v0
    length = diff.length
    if length < 1e-4:
        return None
    mid = (v0 + v1) * 0.5
    q = Vector((0.0, 0.0, 1.0)).rotation_difference(diff.normalized())
    obj = add_part_box(name, (thickness, thickness, length), mid, mat, bevel=bevel, uv_scale=0.8)
    obj.rotation_euler = q.to_euler()
    return obj


def add_cyl_between(name, p0, p1, r_bot, r_top, mat, segs=10):
    v0 = Vector(p0)
    v1 = Vector(p1)
    diff = v1 - v0
    length = diff.length
    if length < 1e-4:
        return None
    mid = (v0 + v1) * 0.5
    q = Vector((0.0, 0.0, 1.0)).rotation_difference(diff.normalized())
    obj = add_part_cyl(name, r_top, r_bot, length, mid, mat, segs=segs, uv_scale=0.9)
    obj.rotation_euler = q.to_euler()
    return obj


def join_objects(objs, target_name):
    valid = [o for o in objs if o is not None and o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in valid:
        o.select_set(True)
    bpy.context.view_layer.objects.active = valid[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = target_name
    joined.data.name = target_name
    bpy.ops.object.select_all(action="DESELECT")
    joined.select_set(True)
    bpy.context.view_layer.objects.active = joined
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return joined


def export_glb(filepath, use_selection=False, export_anims=False):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    kwargs = dict(
        filepath=filepath,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
        export_image_format="JPEG",
        export_jpeg_quality=88,
        use_selection=use_selection,
        export_animations=export_anims,
    )
    if export_anims:
        kwargs["export_nla_strips"] = True
        kwargs["export_nla_strips_merged_animation_name"] = ""
        kwargs["export_skins"] = True
        kwargs["export_def_bones"] = False
        kwargs["export_bake_animation"] = True
        kwargs["export_animation_mode"] = "NLA_TRACKS"
    bpy.ops.export_scene.gltf(**kwargs)
    size_kb = os.path.getsize(filepath) / 1024.0
    print(f"EXPORTED {os.path.relpath(filepath, ROOT)} ({size_kb:.1f} KB)")


def common_mats():
    return {
        "oak": make_tex_mat(
            "timber_oak_beam",
            os.path.join(BLD_TEX, "haus_bauer_timber_oak_beam_diff.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_timber_oak_beam_nor.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_timber_oak_beam_rough.png"),
            roughness=0.88,
        ),
        "planks": make_tex_mat(
            "wood_planks_floor",
            os.path.join(BLD_TEX, "haus_bauer_wood_planks_floor_diff.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_wood_planks_floor_nor.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_wood_planks_floor_rough.png"),
            roughness=0.84,
        ),
        "planks_light": make_tex_mat(
            "wood_planks_light",
            os.path.join(BLD_TEX, "haus_bauer_wood_planks_floor_diff.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_wood_planks_floor_nor.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_wood_planks_floor_rough.png"),
            base_color=(1.0, 0.92, 0.78, 1.0),
            roughness=0.86,
        ),
        "iron": make_tex_mat(
            "iron_rust",
            os.path.join(STR_TEX, "schiene_gerade_iron_rail_rust_diff.jpg"),
            os.path.join(STR_TEX, "schiene_gerade_iron_rail_rust_nor.jpg"),
            os.path.join(STR_TEX, "schiene_gerade_iron_rail_rust_rough.png"),
            base_color=(0.46, 0.46, 0.50, 1.0),
            roughness=0.58,
            metallic=0.78,
        ),
        "steel": make_tex_mat(
            "iron_steel",
            os.path.join(BLD_TEX, "haus_bauer_iron_vault_steel_diff.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_iron_vault_steel_nor.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_iron_vault_steel_rough.png"),
            base_color=(0.58, 0.60, 0.64, 1.0),
            roughness=0.45,
            metallic=0.82,
        ),
        "brass": make_tex_mat(
            "temple_brass",
            os.path.join(BLD_TEX, "haus_kirche_zwei_boegen_temple_brass_diff.jpg"),
            os.path.join(BLD_TEX, "haus_kirche_zwei_boegen_temple_brass_nor.jpg"),
            os.path.join(BLD_TEX, "haus_kirche_zwei_boegen_temple_brass_rough.png"),
            roughness=0.36,
            metallic=0.88,
        ),
        "stone": make_tex_mat(
            "stone_wall_medieval",
            os.path.join(BLD_TEX, "haus_bauer_stone_wall_medieval_diff.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_stone_wall_medieval_nor.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_stone_wall_medieval_rough.png"),
            roughness=0.92,
        ),
        "glass_warm": make_tex_mat(
            "window_warm_glass",
            os.path.join(BLD_TEX, "haus_bauer_window_warm_glass_diff.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_window_warm_glass_nor.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_window_warm_glass_rough.png"),
            os.path.join(BLD_TEX, "haus_bauer_window_warm_glass_emis.jpg"),
            base_color=(1.0, 0.86, 0.54, 1.0),
            roughness=0.18,
            emis_strength=2.2,
        ),
        "rope": make_tex_mat(
            "hemp_rope",
            os.path.join(BLD_TEX, "haus_bauer_roof_thatch_diff.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_roof_thatch_nor.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_roof_thatch_rough.png"),
            base_color=(0.88, 0.76, 0.54, 1.0),
            roughness=0.95,
        ),
        "net": make_tex_mat(
            "fishing_net",
            os.path.join(BLD_TEX, "haus_bauer_roof_thatch_diff.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_roof_thatch_nor.jpg"),
            os.path.join(BLD_TEX, "haus_bauer_roof_thatch_rough.png"),
            base_color=(0.76, 0.70, 0.56, 1.0),
            roughness=0.94,
        ),
        "earth": make_tex_mat(
            "planter_earth",
            os.path.join(PBR_TEX, "earth_diff.jpg"),
            os.path.join(PBR_TEX, "earth_nor.jpg"),
            os.path.join(PBR_TEX, "earth_rough.jpg"),
            base_color=(0.56, 0.44, 0.34, 1.0),
            roughness=0.96,
        ),
        "leaf": make_tex_mat(
            "flower_leaf",
            os.path.join(PBR_TEX, "grass_diff.jpg"),
            os.path.join(PBR_TEX, "grass_nor.jpg"),
            os.path.join(PBR_TEX, "grass_rough.jpg"),
            base_color=(0.36, 0.62, 0.28, 1.0),
            roughness=0.84,
        ),
        "roof_slate_blue": make_tex_mat(
            "roof_slate_blue",
            os.path.join(BLD_TEX, "haus_schmied_roof_slate_blue_diff.jpg"),
            os.path.join(BLD_TEX, "haus_schmied_roof_slate_blue_nor.jpg"),
            os.path.join(BLD_TEX, "haus_schmied_roof_slate_blue_rough.png"),
            roughness=0.84,
        ),
        "canvas": make_tex_mat(
            "canvas_umbrakar",
            os.path.join(BLD_TEX, "haus_marktstand_canvas_umbrakar_diff.jpg"),
            os.path.join(BLD_TEX, "haus_marktstand_canvas_umbrakar_nor.jpg"),
            os.path.join(BLD_TEX, "haus_marktstand_canvas_umbrakar_rough.png"),
            roughness=0.88,
        ),
    }


def build_dorf_laterne():
    reset_scene()
    m = common_mats()
    parts = []
    # Stone plinth foot (z=0..0.34 in Blender Z-up)
    parts.append(add_part_cyl("plinth_bot", 0.24, 0.28, 0.16, (0, 0, 0.08), m["stone"], segs=8))
    parts.append(add_part_cyl("plinth_top", 0.18, 0.23, 0.20, (0, 0, 0.26), m["stone"], segs=8))
    # Iron base collar
    parts.append(add_part_cyl("iron_collar", 0.11, 0.16, 0.12, (0, 0, 0.42), m["iron"], segs=8))
    # Main chamfered oak post
    parts.append(add_part_box("post_oak", (0.14, 0.14, 2.25), (0, 0, 1.56), m["oak"], bevel=0.015))
    # Iron reinforcing straps
    for hz in (0.78, 1.72, 2.48):
        parts.append(add_part_box(f"strap_{hz}", (0.165, 0.165, 0.055), (0, 0, hz), m["iron"], bevel=0.006))
    # Top oak cap & finial
    parts.append(add_part_box("post_cap", (0.20, 0.20, 0.07), (0, 0, 2.71), m["oak"], bevel=0.01))
    parts.append(add_part_cyl("post_finial", 0.01, 0.08, 0.12, (0, 0, 2.80), m["iron"], segs=8))
    # Angled wooden/iron arm extending toward -Y (Godot +Z)
    parts.append(add_part_box("arm_beam", (0.09, 0.72, 0.09), (0, -0.34, 2.52), m["oak"], bevel=0.01))
    parts.append(add_beam_between("arm_brace", (0, -0.05, 2.12), (0, -0.44, 2.49), 0.045, m["iron"], bevel=0.004))
    parts.append(add_part_cyl("arm_hook", 0.016, 0.016, 0.14, (0, -0.60, 2.42), m["iron"], segs=8))
    # Hexagonal lantern body hanging at y=-0.60
    lx, ly = 0.0, -0.60
    parts.append(add_part_cyl("lan_top_ring", 0.045, 0.045, 0.03, (lx, ly, 2.34), m["iron"], segs=8))
    parts.append(add_part_cyl("lan_roof", 0.05, 0.23, 0.14, (lx, ly, 2.26), m["iron"], segs=6, smooth=False))
    parts.append(add_part_cyl("lan_rim_top", 0.18, 0.18, 0.035, (lx, ly, 2.18), m["brass"], segs=6, smooth=False))
    parts.append(add_part_cyl("lan_glass", 0.125, 0.11, 0.28, (lx, ly, 2.03), m["glass_warm"], segs=6, smooth=False))
    for i in range(6):
        a = i * math.pi / 3.0
        px = lx + math.cos(a) * 0.135
        py = ly + math.sin(a) * 0.135
        parts.append(add_part_cyl(f"lan_rib_{i}", 0.012, 0.012, 0.30, (px, py, 2.03), m["iron"], segs=6))
    parts.append(add_part_cyl("lan_base", 0.15, 0.09, 0.07, (lx, ly, 1.87), m["iron"], segs=6, smooth=False))
    parts.append(add_part_cyl("lan_tip", 0.01, 0.04, 0.08, (lx, ly, 1.81), m["brass"], segs=6))

    join_objects(parts, "dorf_laterne")
    export_glb(os.path.join(PROPS_DIR, "dorf_laterne.glb"))


def build_dorf_bank():
    reset_scene()
    m = common_mats()
    parts = []
    # 3 carved wrought-iron leg frames
    for x in (-0.82, 0.0, 0.82):
        # Front leg & back leg (back leg slightly angled up into backrest)
        parts.append(add_part_box(f"leg_f_{x}", (0.055, 0.055, 0.44), (x, -0.19, 0.22), m["iron"], bevel=0.006))
        parts.append(add_part_box(f"foot_f_{x}", (0.09, 0.12, 0.03), (x, -0.19, 0.015), m["iron"], bevel=0.004))
        parts.append(add_part_box(f"leg_b_{x}", (0.055, 0.055, 0.46), (x, 0.19, 0.23), m["iron"], bevel=0.006))
        parts.append(add_part_box(f"foot_b_{x}", (0.09, 0.12, 0.03), (x, 0.19, 0.015), m["iron"], bevel=0.004))
        parts.append(add_part_box(f"seat_bar_{x}", (0.055, 0.46, 0.045), (x, 0.0, 0.42), m["iron"], bevel=0.005))
        if abs(x) > 0.5:
            # Backrest upright & curved armrest
            parts.append(add_beam_between(f"back_up_{x}", (x, 0.19, 0.43), (x, 0.30, 0.90), 0.048, m["iron"], bevel=0.005))
            parts.append(add_beam_between(f"arm_post_{x}", (x, -0.19, 0.44), (x, -0.19, 0.65), 0.044, m["iron"], bevel=0.005))
            parts.append(add_part_box(f"arm_rest_{x}", (0.075, 0.46, 0.045), (x, 0.02, 0.66), m["oak"], bevel=0.008))
            parts.append(add_beam_between(f"brace_{x}", (x, -0.16, 0.18), (x, 0.16, 0.40), 0.032, m["iron"], bevel=0.003))
    # Lower horizontal tie bar
    parts.append(add_part_box("tie_bar", (1.68, 0.045, 0.045), (0, 0.0, 0.22), m["iron"], bevel=0.004))
    # Seat oak planks (4 planks)
    for i, y in enumerate((-0.17, -0.055, 0.06, 0.175)):
        parts.append(add_part_box(f"seat_{i}", (1.92, 0.095, 0.048), (0, y, 0.468), m["planks_light"], bevel=0.008))
    # Backrest oak planks (3 planks tilted ~14 deg)
    tilt = math.radians(-14.0)
    for i, (y, z) in enumerate(((0.225, 0.59), (0.26, 0.725), (0.295, 0.86))):
        parts.append(add_part_box(f"back_{i}", (1.92, 0.042, 0.105), (0, y, z), m["planks"], rot_euler=(tilt, 0, 0), bevel=0.008))
    # Decorative brass bolts
    for x in (-0.82, 0.0, 0.82):
        for y in (-0.17, 0.175):
            parts.append(add_part_cyl(f"bolt_{x}_{y}", 0.014, 0.014, 0.018, (x, y, 0.495), m["brass"], segs=6))

    join_objects(parts, "dorf_bank")
    export_glb(os.path.join(PROPS_DIR, "dorf_bank.glb"))


def build_dorf_wegweiser():
    reset_scene()
    m = common_mats()
    parts = []
    # Stacked stone base collar
    parts.append(add_part_cyl("base_stone_0", 0.34, 0.40, 0.18, (0, 0, 0.09), m["stone"], segs=7, smooth=False))
    parts.append(add_part_cyl("base_stone_1", 0.23, 0.31, 0.18, (0.02, -0.01, 0.25), m["stone"], segs=7, smooth=False))
    # Main timber post
    parts.append(add_part_box("post", (0.17, 0.17, 2.34), (0, 0, 1.32), m["oak"], bevel=0.016))
    parts.append(add_part_cyl("finial_base", 0.13, 0.13, 0.06, (0, 0, 2.51), m["iron"], segs=8))
    parts.append(add_part_cyl("finial_cap", 0.015, 0.11, 0.16, (0, 0, 2.61), m["brass"], segs=8))

    def make_sign_plank(name, z, yaw_deg, length=0.92, side=1.0):
        # Tapered pointed signboard mesh
        bm = bmesh.new()
        hl = length * 0.5
        h = 0.115
        t = 0.024
        if side >= 0:
            profile = [(-0.10, -h), (hl - 0.16, -h), (hl + 0.06, 0.0), (hl - 0.16, h), (-0.10, h)]
        else:
            profile = [(0.10, -h), (-hl + 0.16, -h), (-hl - 0.06, 0.0), (-hl + 0.16, h), (0.10, h)]
        v_f = [bm.verts.new((px, -t, pz)) for px, pz in profile]
        v_b = [bm.verts.new((px, t, pz)) for px, pz in profile]
        bm.faces.new(v_f)
        bm.faces.new(list(reversed(v_b)))
        n = len(profile)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new([v_f[i], v_b[i], v_b[j], v_f[j]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.location = Vector((0.0, 0.0, z))
        obj.rotation_euler = Euler((0.0, 0.0, math.radians(yaw_deg)), "XYZ")
        obj.data.materials.append(m["planks_light"])
        box_uv_object(obj, 0.9)
        return obj

    parts.append(make_sign_plank("sign_1", 2.18, 12.0, 0.96, 1.0))
    parts.append(make_sign_plank("sign_2", 1.88, 128.0, 0.88, 1.0))
    parts.append(make_sign_plank("sign_3", 1.58, -58.0, 0.84, 1.0))
    # Iron mounting collars & bolts
    for z in (1.58, 1.88, 2.18):
        parts.append(add_part_box(f"collar_{z}", (0.205, 0.205, 0.055), (0, 0, z), m["iron"], bevel=0.005))

    join_objects(parts, "dorf_wegweiser")
    export_glb(os.path.join(PROPS_DIR, "dorf_wegweiser.glb"))


def build_dorf_zaun_blumen():
    reset_scene()
    m = common_mats()
    flower_yellow = make_tex_mat("flower_yellow", base_color=(0.95, 0.78, 0.22, 1.0), roughness=0.72)
    flower_red = make_tex_mat("flower_red", base_color=(0.82, 0.24, 0.22, 1.0), roughness=0.72)
    flower_cream = make_tex_mat("flower_cream", base_color=(0.96, 0.90, 0.76, 1.0), roughness=0.74)

    parts = []
    # 3 vertical fence posts across 2.60 m width
    for x in (-1.20, 0.0, 1.20):
        parts.append(add_part_cyl(f"fstone_{x}", 0.14, 0.18, 0.14, (x, 0, 0.07), m["stone"], segs=7, smooth=False))
        parts.append(add_part_box(f"fpost_{x}", (0.125, 0.125, 0.96), (x, 0, 0.48), m["oak"], bevel=0.012))
        parts.append(add_part_cyl(f"fcap_{x}", 0.02, 0.095, 0.08, (x, 0, 1.00), m["oak"], segs=4, rot_euler=(0, 0, math.pi / 4), smooth=False))
    # Horizontal split rails
    for z in (0.34, 0.72):
        parts.append(add_part_box(f"rail_{z}", (2.56, 0.065, 0.10), (0, 0, z), m["planks"], bevel=0.008))
    # Timber flower planter box in front of the fence (-Y side = Godot +Z front)
    for bx in (-0.60, 0.60):
        parts.append(add_part_box(f"planter_box_{bx}", (0.94, 0.34, 0.28), (bx, -0.22, 0.15), m["planks_light"], bevel=0.01))
        parts.append(add_part_box(f"planter_rim_{bx}", (0.99, 0.39, 0.045), (bx, -0.22, 0.295), m["oak"], bevel=0.008))
        parts.append(add_part_box(f"planter_soil_{bx}", (0.86, 0.26, 0.06), (bx, -0.22, 0.265), m["earth"], bevel=0.004))
        for dx, dy, sz, fm in [
            (-0.28, -0.20, 0.11, flower_yellow),
            (-0.08, -0.25, 0.12, flower_red),
            (0.12, -0.18, 0.10, flower_cream),
            (0.30, -0.24, 0.11, flower_yellow),
        ]:
            cx, cy = bx + dx, dy
            # Leaf cluster
            parts.append(add_part_sphere(f"leaf_{bx}_{dx}_a", (sz, sz * 0.9, 0.075), (cx, cy, 0.33), m["leaf"], segs=8, rings=6))
            parts.append(add_part_sphere(f"leaf_{bx}_{dx}_b", (sz * 0.75, sz * 0.7, 0.06), (cx + 0.04, cy - 0.03, 0.36), m["leaf"], segs=8, rings=6))
            # Small blossom heads
            parts.append(add_part_sphere(f"blos_{bx}_{dx}_1", (0.042, 0.042, 0.032), (cx - 0.02, cy - 0.01, 0.42), fm, segs=7, rings=5))
            parts.append(add_part_sphere(f"blos_{bx}_{dx}_2", (0.032, 0.032, 0.025), (cx + 0.05, cy + 0.02, 0.40), fm, segs=7, rings=5))

    join_objects(parts, "dorf_zaun_blumen")
    export_glb(os.path.join(PROPS_DIR, "dorf_zaun_blumen.glb"))


def build_hafen_netzgestell():
    reset_scene()
    m = common_mats()
    cork = make_tex_mat("cork_float", base_color=(0.76, 0.56, 0.34, 1.0), roughness=0.92)
    parts = []
    # Two A-frames at x=-1.25 and x=+1.25
    for x in (-1.25, 1.25):
        parts.append(add_cyl_between(f"af_f_{x}", (x, -0.68, 0.0), (x, 0.04, 2.12), 0.068, 0.052, m["oak"], segs=9))
        parts.append(add_cyl_between(f"af_b_{x}", (x, 0.68, 0.0), (x, -0.04, 2.12), 0.068, 0.052, m["oak"], segs=9))
        parts.append(add_part_box(f"af_tie_{x}", (0.075, 0.92, 0.085), (x, 0.0, 0.78), m["oak"], bevel=0.008))
        parts.append(add_part_cyl(f"lash_{x}", 0.095, 0.095, 0.09, (x, 0.0, 1.98), m["rope"], segs=10))
    # Top ridge pole & lower net bar
    parts.append(add_cyl_between("ridge_pole", (-1.52, 0.0, 1.97), (1.52, 0.0, 1.97), 0.055, 0.055, m["oak"], segs=10))
    parts.append(add_cyl_between("low_bar", (-1.30, -0.26, 0.68), (1.30, -0.26, 0.68), 0.036, 0.036, m["oak"], segs=8))
    # Draped fishing net ribbon strands (vertical + diagonal lattice with natural sag)
    for i in range(13):
        t = i / 12.0
        x = -1.08 + t * 2.16
        sag = math.sin(t * math.pi) * 0.16
        # Front drape
        pts_f = [
            (x, 0.0, 1.97),
            (x, -0.09 - sag * 0.35, 1.48 - sag * 0.2),
            (x, -0.20 - sag * 0.5, 1.00 - sag * 0.35),
            (x, -0.28 - sag * 0.3, 0.56 - sag * 0.2),
        ]
        for k in range(len(pts_f) - 1):
            parts.append(add_cyl_between(f"nf_{i}_{k}", pts_f[k], pts_f[k + 1], 0.013, 0.013, m["net"], segs=6))
        # Back shorter drape
        parts.append(add_cyl_between(f"nb_{i}", (x, 0.0, 1.97), (x, 0.14 + sag * 0.3, 1.15 - sag * 0.2), 0.012, 0.012, m["net"], segs=6))
    # Horizontal net cords + cork floats along the top and lower fold
    for z_f, y_f in ((1.72, -0.05), (1.42, -0.11), (1.10, -0.19), (0.80, -0.24), (0.58, -0.28)):
        prev = None
        for i in range(11):
            t = i / 10.0
            x = -1.08 + t * 2.16
            sag = math.sin(t * math.pi) * 0.11
            p = (x, y_f - sag * 0.45, z_f - sag)
            if prev is not None:
                parts.append(add_cyl_between(f"nh_{z_f}_{i}", prev, p, 0.011, 0.011, m["net"], segs=6))
            prev = p
    for i in range(9):
        t = i / 8.0
        x = -1.00 + t * 2.00
        sag = math.sin(t * math.pi) * 0.11
        parts.append(add_part_cyl(f"cork_{i}", 0.036, 0.036, 0.075, (x, -0.29 - sag * 0.45, 0.56 - sag), cork, segs=8, rot_euler=(0, math.pi / 2, 0)))
    # Coiled rope beside the left A-frame on the ground
    for k in range(3):
        r = 0.22 - k * 0.03
        parts.append(add_part_cyl(f"coil_{k}", r, r + 0.01, 0.045, (-0.75, 0.36, 0.022 + k * 0.042), m["rope"], segs=12))

    join_objects(parts, "hafen_netzgestell")
    export_glb(os.path.join(PROPS_DIR, "hafen_netzgestell.glb"))


def _add_crate(parts, prefix, center, sz, yaw_deg, wood_mat, trim_mat):
    cx, cy, cz = center
    rot = (0.0, 0.0, math.radians(yaw_deg))
    c_mat = Matrix.Translation((cx, cy, cz)) @ Euler(rot, "XYZ").to_matrix().to_4x4()

    def local_box(name, size, loc, mat):
        o = add_part_box(f"{prefix}_{name}", size, (0, 0, 0), mat, bevel=0.008, uv_scale=0.9)
        o.matrix_world = c_mat @ Matrix.Translation(loc)
        parts.append(o)

    sx, sy, sz_h = sz
    local_box("core", (sx - 0.04, sy - 0.04, sz_h - 0.04), (0, 0, sz_h * 0.5), wood_mat)
    # Corner frame beams
    t = 0.065
    for px in (-sx * 0.5 + t * 0.5, sx * 0.5 - t * 0.5):
        for py in (-sy * 0.5 + t * 0.5, sy * 0.5 - t * 0.5):
            local_box(f"cp_{px}_{py}", (t, t, sz_h), (px, py, sz_h * 0.5), trim_mat)
    for pz in (t * 0.5, sz_h - t * 0.5):
        local_box(f"bx1_{pz}", (sx, t, t), (0, -sy * 0.5 + t * 0.5, pz), trim_mat)
        local_box(f"bx2_{pz}", (sx, t, t), (0, sy * 0.5 - t * 0.5, pz), trim_mat)
        local_box(f"by1_{pz}", (t, sy, t), (-sx * 0.5 + t * 0.5, 0, pz), trim_mat)
        local_box(f"by2_{pz}", (t, sy, t), (sx * 0.5 - t * 0.5, 0, pz), trim_mat)


def _add_barrel(parts, prefix, loc, radius, height, wood_mat, iron_mat):
    bx, by, bz = loc
    bm = bmesh.new()
    segs = 14
    rings = 5
    ring_verts = []
    for r_i in range(rings):
        t = r_i / (rings - 1)
        z = t * height
        bulge = 1.0 + 0.14 * math.sin(t * math.pi)
        rv = []
        for s_i in range(segs):
            a = s_i * (TAU := math.tau) / segs
            rv.append(bm.verts.new((math.cos(a) * radius * bulge, math.sin(a) * radius * bulge, z)))
        ring_verts.append(rv)
    for r_i in range(rings - 1):
        for s_i in range(segs):
            ns = (s_i + 1) % segs
            bm.faces.new([ring_verts[r_i][s_i], ring_verts[r_i][ns], ring_verts[r_i + 1][ns], ring_verts[r_i + 1][s_i]])
    bm.faces.new(list(reversed(ring_verts[0])))
    bm.faces.new(ring_verts[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(f"{prefix}_body")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"{prefix}_body", mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = Vector((bx, by, bz))
    obj.data.materials.append(wood_mat)
    for p in mesh.polygons:
        p.use_smooth = True
    box_uv_object(obj, 1.0)
    parts.append(obj)
    for t_h in (0.14, 0.38, 0.66, 0.88):
        bulge = 1.0 + 0.14 * math.sin(t_h * math.pi)
        hr = radius * bulge + 0.008
        parts.append(add_part_cyl(f"{prefix}_hoop_{t_h}", hr, hr, 0.042, (bx, by, bz + height * t_h), iron_mat, segs=segs))


def build_hafen_kisten_faesser():
    reset_scene()
    m = common_mats()
    parts = []
    _add_crate(parts, "crate_lg", (-0.42, -0.14, 0.0), (0.86, 0.72, 0.72), 11.0, m["planks_light"], m["oak"])
    _add_crate(parts, "crate_sm", (-0.36, -0.12, 0.72), (0.52, 0.48, 0.46), -18.0, m["planks"], m["oak"])
    _add_barrel(parts, "bar_1", (0.48, -0.24, 0.0), 0.25, 0.76, m["planks"], m["iron"])
    _add_barrel(parts, "bar_2", (0.56, 0.34, 0.0), 0.23, 0.68, m["oak"], m["iron"])
    # Coiled rope near crate base
    for k in range(3):
        r = 0.20 - k * 0.025
        parts.append(add_part_cyl(f"rope_coil_{k}", r, r + 0.01, 0.04, (-0.18, 0.48, 0.02 + k * 0.038), m["rope"], segs=12))
    join_objects(parts, "hafen_kisten_faesser")
    export_glb(os.path.join(PROPS_DIR, "hafen_kisten_faesser.glb"))


def build_hafen_unterstand():
    reset_scene()
    m = common_mats()
    parts = []
    # Stone footing pads for 6 oak posts (4.0m wide X, 2.6m deep Y)
    xs = (-1.90, 0.0, 1.90)
    ys = (-1.20, 1.20)
    for x in xs:
        for y in ys:
            parts.append(add_part_cyl(f"pad_{x}_{y}", 0.17, 0.21, 0.18, (x, y, 0.09), m["stone"], segs=8, smooth=False))
            parts.append(add_part_box(f"post_{x}_{y}", (0.17, 0.17, 2.22), (x, y, 1.24), m["oak"], bevel=0.014))
            # Diagonal knee braces
            if x < 1.0:
                parts.append(add_beam_between(f"br_x_{x}_{y}_p", (x + 0.06, y, 1.72), (x + 0.56, y, 2.22), 0.085, m["oak"], bevel=0.008))
            if x > -1.0:
                parts.append(add_beam_between(f"br_x_{x}_{y}_n", (x - 0.06, y, 1.72), (x - 0.56, y, 2.22), 0.085, m["oak"], bevel=0.008))
    # Top wall beams & cross ties
    for y in ys:
        parts.append(add_part_box(f"plate_{y}", (4.20, 0.18, 0.18), (0, y, 2.34), m["oak"], bevel=0.014))
    for x in xs:
        parts.append(add_part_box(f"tie_{x}", (0.16, 2.68, 0.16), (x, 0, 2.34), m["oak"], bevel=0.012))
    # Rear lower plank half-wall for wind shelter (+Y is back -> Godot -Z)
    parts.append(add_part_box("back_wall", (3.76, 0.11, 1.38), (0, 1.20, 0.84), m["planks"], bevel=0.01))
    parts.append(add_part_box("back_cap", (3.86, 0.18, 0.08), (0, 1.20, 1.54), m["oak"], bevel=0.008))
    # Side left windbreak half-wall
    parts.append(add_part_box("side_wall_l", (0.11, 2.34, 1.05), (-1.90, 0, 0.68), m["planks"], bevel=0.01))
    # Timber floor planks (thin lip on ground)
    parts.append(add_part_box("floor_deck", (3.96, 2.54, 0.08), (0, 0, 0.04), m["planks_light"], bevel=0.008, uv_scale=0.6))
    # Pitched gable roof using material "roof_slate_blue" so desert swaps to thatch automatically!
    span_y = 3.24
    half_y = span_y * 0.5
    rise_z = 0.82
    slope_len = math.sqrt(half_y * half_y + rise_z * rise_z) + 0.14
    ang = math.atan2(rise_z, half_y)
    for side in (-1.0, 1.0):
        roof_slab = add_part_box(
            f"roof_slope_{side}",
            (4.56, slope_len, 0.12),
            (0.0, side * half_y * 0.5, 2.40 + rise_z * 0.5),
            m["roof_slate_blue"],
            rot_euler=(-side * ang, 0.0, 0.0),
            bevel=0.01,
            uv_scale=0.55,
        )
        parts.append(roof_slab)
    parts.append(add_part_box("roof_ridge", (4.62, 0.18, 0.18), (0, 0, 3.24), m["oak"], bevel=0.012))
    # Cargo crates, barrel & hanging warm lantern inside shelter
    _add_crate(parts, "sh_crate", (-1.15, 0.55, 0.08), (0.76, 0.64, 0.66), 6.0, m["planks_light"], m["oak"])
    _add_barrel(parts, "sh_bar", (-0.30, 0.68, 0.08), 0.24, 0.72, m["planks"], m["iron"])
    parts.append(add_part_box("sh_bench", (1.28, 0.42, 0.07), (1.02, 0.72, 0.48), m["planks_light"], bevel=0.008))
    for lx in (0.55, 1.48):
        parts.append(add_part_box(f"sh_bleg_{lx}", (0.09, 0.36, 0.40), (lx, 0.72, 0.28), m["oak"], bevel=0.006))
    # Hanging lantern
    parts.append(add_part_cyl("sh_lhook", 0.015, 0.015, 0.34, (0.0, -0.15, 2.18), m["iron"], segs=8))
    parts.append(add_part_cyl("sh_lroof", 0.04, 0.18, 0.10, (0.0, -0.15, 2.00), m["iron"], segs=6, smooth=False))
    parts.append(add_part_cyl("sh_lglass", 0.10, 0.09, 0.22, (0.0, -0.15, 1.85), m["glass_warm"], segs=6, smooth=False))
    parts.append(add_part_cyl("sh_lbase", 0.12, 0.08, 0.06, (0.0, -0.15, 1.72), m["iron"], segs=6, smooth=False))

    join_objects(parts, "hafen_unterstand")
    export_glb(os.path.join(PROPS_DIR, "hafen_unterstand.glb"))


def build_bewohner_dorf():
    """Sculpted, UV-mapped, rigged human villager (~1.72 m tall).

    In Blender Z-up, character faces -Y so glTF export (export_yup=True) faces +Z in Godot,
    matching zwerg_dorf.glb exactly!
    """
    reset_scene()

    # Materials (tintable by VillageResident.gd per role via material name)
    skin_mat = make_tex_mat(
        "villager_skin",
        base_color=(0.86, 0.67, 0.54, 1.0),
        roughness=0.68,
    )
    tunic_mat = make_tex_mat(
        "villager_tunic",
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_diff.jpg"),
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_nor.jpg"),
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_rough.png"),
        base_color=(0.76, 0.72, 0.62, 1.0),
        roughness=0.88,
        uv_scale=(2.0, 2.0, 1.0),
    )
    accent_mat = make_tex_mat(
        "villager_accent",
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_diff.jpg"),
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_nor.jpg"),
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_rough.png"),
        base_color=(0.62, 0.28, 0.20, 1.0),
        roughness=0.86,
        uv_scale=(2.0, 2.0, 1.0),
    )
    pants_mat = make_tex_mat(
        "villager_pants",
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_diff.jpg"),
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_nor.jpg"),
        os.path.join(BLD_TEX, "haus_schmied_fachwerk_plaster_rough.png"),
        base_color=(0.30, 0.26, 0.22, 1.0),
        roughness=0.92,
        uv_scale=(2.0, 2.0, 1.0),
    )
    leather_mat = make_tex_mat(
        "villager_leather",
        os.path.join(BLD_TEX, "haus_bauer_timber_oak_beam_diff.jpg"),
        os.path.join(BLD_TEX, "haus_bauer_timber_oak_beam_nor.jpg"),
        os.path.join(BLD_TEX, "haus_bauer_timber_oak_beam_rough.png"),
        base_color=(0.38, 0.24, 0.14, 1.0),
        roughness=0.66,
    )
    hair_mat = make_tex_mat(
        "villager_hair",
        os.path.join(PBR_TEX, "bark_dark_diff.jpg"),
        os.path.join(PBR_TEX, "bark_dark_nor.jpg"),
        os.path.join(PBR_TEX, "bark_dark_rough.jpg"),
        base_color=(0.38, 0.26, 0.18, 1.0),
        roughness=0.85,
    )
    brass_mat = make_tex_mat(
        "villager_brass",
        os.path.join(BLD_TEX, "haus_kirche_zwei_boegen_temple_brass_diff.jpg"),
        os.path.join(BLD_TEX, "haus_kirche_zwei_boegen_temple_brass_nor.jpg"),
        os.path.join(BLD_TEX, "haus_kirche_zwei_boegen_temple_brass_rough.png"),
        roughness=0.35,
        metallic=0.88,
    )
    eye_mat = make_tex_mat("villager_eye", base_color=(0.07, 0.08, 0.10, 1.0), roughness=0.22)

    # Create Armature first
    arm_data = bpy.data.armatures.new("bewohner_dorf_Armature")
    arm_obj = bpy.data.objects.new("bewohner_dorf_Rig", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def add_bone(name, head, tail, parent=None):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent:
            b.parent = eb[parent]
        return b

    add_bone("Root", (0, 0, 0.0), (0, 0, 0.20))
    add_bone("Hips", (0, 0, 0.88), (0, 0, 1.00), "Root")
    add_bone("Spine", (0, 0, 1.00), (0, 0, 1.18), "Hips")
    add_bone("Chest", (0, 0, 1.18), (0, 0, 1.40), "Spine")
    add_bone("Neck", (0, 0, 1.40), (0, 0, 1.48), "Chest")
    add_bone("Head", (0, 0, 1.48), (0, 0, 1.72), "Neck")

    for side, sx in (("L", 1.0), ("R", -1.0)):
        add_bone(f"UpperArm_{side}", (sx * 0.22, 0.0, 1.34), (sx * 0.25, 0.0, 1.08), "Chest")
        add_bone(f"LowerArm_{side}", (sx * 0.25, 0.0, 1.08), (sx * 0.27, 0.0, 0.83), f"UpperArm_{side}")
        add_bone(f"Hand_{side}", (sx * 0.27, 0.0, 0.83), (sx * 0.28, 0.0, 0.72), f"LowerArm_{side}")

        add_bone(f"UpperLeg_{side}", (sx * 0.105, 0.0, 0.88), (sx * 0.105, 0.0, 0.48), "Hips")
        add_bone(f"LowerLeg_{side}", (sx * 0.105, 0.0, 0.48), (sx * 0.105, 0.0, 0.12), f"UpperLeg_{side}")
        add_bone(f"Foot_{side}", (sx * 0.105, 0.0, 0.12), (sx * 0.105, -0.16, 0.04), f"LowerLeg_{side}")

    bpy.ops.object.mode_set(mode="OBJECT")

    # Build mesh parts tagged with exact bone name for crisp, artifact-free skinning
    weighted_parts = []

    def reg(obj, bone_name):
        weighted_parts.append((obj, bone_name))

    # Pelvis / Tunic skirt & belt
    reg(add_part_cyl("pelvis_tunic", 0.175, 0.215, 0.26, (0, 0, 0.88), tunic_mat, segs=14), "Hips")
    reg(add_part_cyl("belt", 0.184, 0.184, 0.065, (0, 0, 0.99), leather_mat, segs=14), "Hips")
    reg(add_part_box("buckle", (0.068, 0.032, 0.068), (0, -0.185, 0.99), brass_mat, bevel=0.008), "Hips")
    reg(add_part_box("pouch", (0.095, 0.065, 0.11), (0.19, -0.05, 0.91), leather_mat, bevel=0.014), "Hips")
    # Abdomen / Waist tunic
    reg(add_part_cyl("spine_tunic", 0.185, 0.165, 0.20, (0, 0, 1.09), tunic_mat, segs=14), "Spine")
    # Chest, vest/tabard accent & shoulder mantle
    reg(add_part_cyl("chest_torso", 0.215, 0.185, 0.26, (0, 0, 1.28), tunic_mat, segs=14), "Chest")
    reg(add_part_sphere("shoulder_mantle", (0.255, 0.165, 0.095), (0, 0.005, 1.375), accent_mat, segs=14, rings=8), "Chest")
    reg(add_part_box("tabard_front", (0.16, 0.032, 0.34), (0, -0.188, 1.19), accent_mat, bevel=0.012), "Chest")
    reg(add_part_box("tabard_back", (0.16, 0.032, 0.34), (0, 0.188, 1.19), accent_mat, bevel=0.012), "Chest")
    # Collar & Neck
    reg(add_part_cyl("collar", 0.11, 0.145, 0.06, (0, 0, 1.41), accent_mat, segs=12), "Chest")
    reg(add_part_cyl("neck", 0.062, 0.072, 0.12, (0, 0, 1.46), skin_mat, segs=12), "Neck")
    # Head, face features (facing -Y in Blender -> +Z in Godot!)
    reg(add_part_sphere("head_skull", (0.118, 0.125, 0.132), (0, 0.0, 1.595), skin_mat, segs=16, rings=12), "Head")
    reg(add_part_sphere("nose", (0.022, 0.036, 0.026), (0, -0.128, 1.580), skin_mat, segs=8, rings=6), "Head")
    reg(add_part_sphere("hair_cap", (0.126, 0.134, 0.098), (0, 0.018, 1.650), hair_mat, segs=14, rings=9), "Head")
    reg(add_part_sphere("hair_back", (0.115, 0.075, 0.105), (0, 0.088, 1.575), hair_mat, segs=12, rings=8), "Head")
    for sx in (-1.0, 1.0):
        reg(add_part_sphere(f"ear_{sx}", (0.020, 0.028, 0.036), (sx * 0.118, 0.005, 1.595), skin_mat, segs=8, rings=6), "Head")
        reg(add_part_sphere(f"eye_{sx}", (0.017, 0.014, 0.017), (sx * 0.044, -0.114, 1.612), eye_mat, segs=8, rings=6), "Head")
        reg(add_part_box(f"brow_{sx}", (0.044, 0.016, 0.012), (sx * 0.044, -0.116, 1.635), hair_mat, bevel=0.003), "Head")
    # Arms & Hands
    for side, sx in (("L", 1.0), ("R", -1.0)):
        reg(add_part_sphere(f"sh_pad_{side}", (0.078, 0.078, 0.078), (sx * 0.22, 0.0, 1.34), tunic_mat, segs=12, rings=8), f"UpperArm_{side}")
        reg(add_part_cyl(f"uarm_{side}", 0.056, 0.064, 0.26, (sx * 0.235, 0.0, 1.21), tunic_mat, segs=12), f"UpperArm_{side}")
        reg(add_part_cyl(f"elbow_{side}", 0.052, 0.052, 0.055, (sx * 0.25, 0.0, 1.08), accent_mat, segs=10), f"LowerArm_{side}")
        reg(add_part_cyl(f"larm_{side}", 0.044, 0.052, 0.24, (sx * 0.26, 0.0, 0.96), skin_mat, segs=12), f"LowerArm_{side}")
        reg(add_part_cyl(f"bracer_{side}", 0.050, 0.052, 0.08, (sx * 0.266, 0.0, 0.88), leather_mat, segs=10), f"LowerArm_{side}")
        reg(add_part_sphere(f"hand_{side}", (0.042, 0.036, 0.056), (sx * 0.275, -0.01, 0.785), skin_mat, segs=10, rings=8), f"Hand_{side}")
    # Legs & Boots (standing solidly on Z=0!)
    for side, sx in (("L", 1.0), ("R", -1.0)):
        reg(add_part_cyl(f"uleg_{side}", 0.076, 0.088, 0.40, (sx * 0.105, 0.0, 0.68), pants_mat, segs=12), f"UpperLeg_{side}")
        reg(add_part_sphere(f"knee_{side}", (0.074, 0.074, 0.074), (sx * 0.105, 0.0, 0.48), pants_mat, segs=10, rings=8), f"LowerLeg_{side}")
        reg(add_part_cyl(f"lleg_{side}", 0.068, 0.074, 0.36, (sx * 0.105, 0.0, 0.30), leather_mat, segs=12), f"LowerLeg_{side}")
        reg(add_part_cyl(f"boot_cuff_{side}", 0.078, 0.074, 0.07, (sx * 0.105, 0.0, 0.40), leather_mat, segs=12), f"LowerLeg_{side}")
        reg(add_part_box(f"boot_{side}", (0.115, 0.245, 0.12), (sx * 0.105, -0.055, 0.06), leather_mat, bevel=0.028), f"Foot_{side}")

    # Assign vertex groups before joining so weights merge cleanly
    for obj, bone_name in weighted_parts:
        vg = obj.vertex_groups.new(name=bone_name)
        vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")

    mesh_obj = join_objects([p[0] for p in weighted_parts], "bewohner_dorf")
    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj

    # Animate 3 looping actions on Armature pose bones -> NLA tracks
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    pb = arm_obj.pose.bones
    for b in pb:
        b.rotation_mode = "XYZ"

    def clear_pose():
        for b in pb:
            b.location = (0, 0, 0)
            b.rotation_euler = (0, 0, 0)

    def key_all(frame, bone_names):
        for bn in bone_names:
            b = pb[bn]
            b.keyframe_insert(data_path="rotation_euler", frame=frame)
            if bn == "Hips":
                b.keyframe_insert(data_path="location", frame=frame)

    def push_nla(action, start_f, end_f):
        track = arm_obj.animation_data.nla_tracks.new()
        track.name = action.name
        strip = track.strips.new(action.name, start_f, action)
        strip.action_frame_start = start_f
        strip.action_frame_end = end_f
        track.mute = False

    arm_obj.animation_data_create()
    anim_bones = [
        "Hips", "Spine", "Chest", "Head",
        "UpperArm_L", "LowerArm_L", "UpperArm_R", "LowerArm_R",
        "UpperLeg_L", "LowerLeg_L", "UpperLeg_R", "LowerLeg_R",
    ]

    # 1) Idle (48 frames = 2.0s @ 24fps)
    act_idle = bpy.data.actions.new("Idle")
    arm_obj.animation_data.action = act_idle
    for f, breathe, sway, head_turn in (
        (1, 0.0, 0.0, 0.0),
        (13, 0.012, 0.03, 0.08),
        (25, 0.0, 0.0, 0.0),
        (37, 0.012, -0.03, -0.08),
        (49, 0.0, 0.0, 0.0),
    ):
        clear_pose()
        pb["Hips"].location = (0, 0, breathe * 0.5)
        pb["Chest"].rotation_euler = (breathe * 2.2, 0, sway)
        pb["Head"].rotation_euler = (0.02, 0, head_turn)
        pb["UpperArm_L"].rotation_euler = (0.04, 0.06, 0.0)
        pb["UpperArm_R"].rotation_euler = (0.04, -0.06, 0.0)
        key_all(f, anim_bones)
    push_nla(act_idle, 1, 49)

    # 2) Walk (24 frames = 1.0s stride loop)
    act_walk = bpy.data.actions.new("Walk")
    arm_obj.animation_data.action = act_walk
    for f, phase in ((1, 0.0), (7, 1.0), (13, 0.0), (19, -1.0), (25, 0.0)):
        clear_pose()
        hip_bob = 0.025 * abs(phase)
        pb["Hips"].location = (0, 0, hip_bob)
        pb["Hips"].rotation_euler = (0, 0, 0.06 * phase)
        pb["Chest"].rotation_euler = (0.06, 0, -0.08 * phase)
        pb["UpperLeg_L"].rotation_euler = (0.48 * phase, 0, 0)
        pb["LowerLeg_L"].rotation_euler = (-0.28 * max(0.0, -phase), 0, 0)
        pb["UpperLeg_R"].rotation_euler = (-0.48 * phase, 0, 0)
        pb["LowerLeg_R"].rotation_euler = (-0.28 * max(0.0, phase), 0, 0)
        pb["UpperArm_L"].rotation_euler = (-0.42 * phase, 0.06, 0)
        pb["LowerArm_L"].rotation_euler = (0.22 * max(0.0, phase) + 0.10, 0, 0)
        pb["UpperArm_R"].rotation_euler = (0.42 * phase, -0.06, 0)
        pb["LowerArm_R"].rotation_euler = (0.22 * max(0.0, -phase) + 0.10, 0, 0)
        key_all(f, anim_bones)
    push_nla(act_walk, 1, 25)

    # 3) Wave (36 frames = 1.5s friendly greeting with right arm genuinely lifted overhead)
    # Bone UpperArm_R points straight down (-Z world); local +Y runs along bone shaft, so rotate around local Z / X (NOT Y!)
    act_wave = bpy.data.actions.new("Wave")
    arm_obj.animation_data.action = act_wave
    # Choose the sign of local Z / X that raises Hand_R highest in world Z
    best_upper = (-0.35, 0.0, 2.35)
    best_z = -999.0
    for rx in (-0.35, 0.35):
        for rz in (-2.35, 2.35):
            clear_pose()
            pb["UpperArm_R"].rotation_euler = (rx, 0.0, rz)
            pb["LowerArm_R"].rotation_euler = (0.0, 0.0, 0.25)
            bpy.context.view_layer.update()
            hz = (arm_obj.matrix_world @ pb["Hand_R"].tail).z
            if hz > best_z:
                best_z = hz
                best_upper = (rx, 0.0, rz)
    print(f"WAVE_CALIBRATION best_upper={best_upper} max_hand_r_z={best_z:.3f}m")
    # Also find the local axis on LowerArm_R that sweeps horizontally (world X) for natural wave
    wave_axis_idx = 2
    best_dx = -1.0
    for ax_i in (0, 2):
        rot_v = [0.0, 0.0, 0.0]
        rot_v[ax_i] = 0.45
        clear_pose()
        pb["UpperArm_R"].rotation_euler = best_upper
        pb["LowerArm_R"].rotation_euler = tuple(rot_v)
        bpy.context.view_layer.update()
        hx_pos = (arm_obj.matrix_world @ pb["Hand_R"].tail).x
        rot_v[ax_i] = -0.45
        pb["LowerArm_R"].rotation_euler = tuple(rot_v)
        bpy.context.view_layer.update()
        hx_neg = (arm_obj.matrix_world @ pb["Hand_R"].tail).x
        dx = abs(hx_pos - hx_neg)
        if dx > best_dx:
            best_dx = dx
            wave_axis_idx = ax_i
    for f, wave_ang in ((1, 0.0), (9, -0.36), (18, 0.38), (27, -0.34), (37, 0.0)):
        clear_pose()
        pb["Chest"].rotation_euler = (0.04, 0.0, -0.05)
        pb["Head"].rotation_euler = (0.0, 0.0, -0.08)
        pb["UpperArm_R"].rotation_euler = best_upper
        la = [0.0, 0.0, 0.0]
        la[wave_axis_idx] = wave_ang
        pb["LowerArm_R"].rotation_euler = tuple(la)
        pb["UpperArm_L"].rotation_euler = (0.04, 0.0, 0.08)
        key_all(f, anim_bones)
    push_nla(act_wave, 1, 37)
    bpy.context.scene.frame_set(18)
    bpy.context.view_layer.update()
    hand_r_z_f18 = (arm_obj.matrix_world @ pb["Hand_R"].tail).z
    print(f"WAVE_CHECK frame=18 Hand_R.tail world Z = {hand_r_z_f18:.3f}m (wave_axis={wave_axis_idx})")
    assert hand_r_z_f18 > 1.55, f"Wave Hand_R.tail too low: {hand_r_z_f18:.3f}m"

    arm_obj.animation_data.action = None
    bpy.ops.object.mode_set(mode="OBJECT")

    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    export_glb(os.path.join(NPCS_DIR, "bewohner_dorf.glb"), use_selection=True, export_anims=True)


if __name__ == "__main__":
    build_dorf_laterne()
    build_dorf_bank()
    build_dorf_wegweiser()
    build_dorf_zaun_blumen()
    build_hafen_netzgestell()
    build_hafen_kisten_faesser()
    build_hafen_unterstand()
    build_bewohner_dorf()
    print("ALL 8 v0.50.0 GLBs BUILT SUCCESSFULLY.")
