import bpy
import json
import math
import os
import sys
from mathutils import Vector

OUTPUT_DIR = os.path.abspath(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "generated"))
FBX_DIR = os.path.join(OUTPUT_DIR, "fbx")
PREVIEW_DIR = os.path.join(OUTPUT_DIR, "previews")
os.makedirs(FBX_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for collection in list(bpy.data.collections):
    bpy.data.collections.remove(collection)

scene = bpy.context.scene
scene.unit_settings.system = "NONE"
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_x = 384
scene.render.resolution_y = 384
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.film_transparent = False
scene.view_settings.view_transform = "AgX"
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.035, 0.045, 0.08, 1)
scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.5


def color(value):
    value = value.lstrip("#")
    return tuple(int(value[index:index + 2], 16) / 255 for index in (0, 2, 4))


def material(name, hex_color, metallic=0.0, roughness=0.45, emission=0.0):
    mat = bpy.data.materials.new(name)
    rgb = color(hex_color)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    if emission > 0:
        shader.inputs["Emission Color"].default_value = (*rgb, 1)
        shader.inputs["Emission Strength"].default_value = emission
    return mat


M = {
    "navy": material("Midnight Navy", "17233C", 0.35, 0.32),
    "blue": material("Cannon Blue", "334A78", 0.45, 0.3),
    "cyan": material("Neon Cyan", "27E5F2", 0.25, 0.25, 2.5),
    "gold": material("Warm Gold", "F7C843", 0.55, 0.28),
    "orange": material("Ember Orange", "FF6B35", 0.1, 0.35, 1.2),
    "yellow": material("Volt Yellow", "FFE45C", 0.15, 0.3, 2.0),
    "cream": material("Soft Cream", "FFF1D6", 0.0, 0.55),
    "white": material("Pure White", "FFFFFF", 0.0, 0.35),
    "black": material("Eye Black", "101522", 0.0, 0.3),
    "purple": material("Void Purple", "8B5CF6", 0.25, 0.3, 1.4),
    "magenta": material("Void Magenta", "F472D0", 0.15, 0.25, 2.2),
    "ice": material("Frost Ice", "8BE9FD", 0.2, 0.22, 1.5),
    "ice_dark": material("Frost Blue", "58C7F3", 0.25, 0.35),
    "green": material("Starter Green", "70D6A5", 0.0, 0.5),
    "green_dark": material("Starter Teal", "2E8B78", 0.1, 0.45),
    "red": material("Crown Red", "E84A5F", 0.1, 0.4),
    "rock": material("Platform Rock", "3B4262", 0.1, 0.75),
    "grass": material("Platform Top", "39BFA7", 0.05, 0.65),
    "floor": material("Preview Floor", "202A44", 0.0, 0.8),
}


def activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def move_to(obj, coll):
    for current in list(obj.users_collection):
        current.objects.unlink(obj)
    coll.objects.link(obj)


def finish(obj, name, mat, coll, parent=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    obj.name = name
    move_to(obj, coll)
    if mat:
        obj.data.materials.append(mat)
    obj.parent = parent
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def empty(name, coll, parent=None, loc=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    coll.objects.link(obj)
    obj["export_name"] = name
    obj.empty_display_type = "PLAIN_AXES"
    obj.empty_display_size = 0.35
    obj.parent = parent
    obj.location = loc
    return obj


def collection(name):
    coll = bpy.data.collections.new(name)
    scene.collection.children.link(coll)
    return coll


def cube(name, loc, dims, mat, coll, parent=None, bevel=0.0, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.object
    obj.dimensions = dims
    activate(obj)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(obj, name, mat, coll, parent, loc, rot)
    if bevel > 0:
        modifier = obj.modifiers.new("Soft edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 2
    return obj


def ico(name, loc, scale, mat, coll, parent=None, subdivisions=2, smooth=False):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1)
    obj = bpy.context.object
    obj.scale = scale
    activate(obj)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(obj, name, mat, coll, parent, loc)
    for polygon in obj.data.polygons:
        polygon.use_smooth = smooth
    return obj


def cylinder(name, loc, radius, depth, mat, coll, parent=None, vertices=12, rot=(0, 0, 0), bevel=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth)
    obj = finish(bpy.context.object, name, mat, coll, parent, loc, rot)
    if bevel > 0:
        modifier = obj.modifiers.new("Soft edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 2
    return obj


def cone(name, loc, radius1, radius2, depth, mat, coll, parent=None, vertices=8, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius1, radius2=radius2, depth=depth)
    return finish(bpy.context.object, name, mat, coll, parent, loc, rot)


def torus(name, loc, major, minor, mat, coll, parent=None, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=6, major_radius=major, minor_radius=minor)
    return finish(bpy.context.object, name, mat, coll, parent, loc, rot)


def tube(name, points, radius, mat, coll, parent=None):
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions = "3D"
    data.resolution_u = 1
    data.bevel_depth = radius
    data.bevel_resolution = 1
    spline = data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for point, value in zip(spline.points, points):
        point.co = (*value, 1)
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    data.materials.append(mat)
    activate(obj)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.object
    obj.parent = parent
    return obj


def mesh_object(name, vertices, faces, mat, coll, parent=None, loc=(0, 0, 0)):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    data.materials.append(mat)
    obj.parent = parent
    obj.location = loc
    return obj


def join_group(objects, parent, name):
    for obj in objects:
        activate(obj)
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = name
    joined.parent = parent
    return joined


def join_asset(root, coll):
    groups = {}
    for obj in list(coll.objects):
        if obj.type == "MESH":
            groups.setdefault(obj.parent, []).append(obj)
    for parent, objects in groups.items():
        join_group(objects, parent, (parent.name if parent else root.name) + "_Mesh")


def select_hierarchy(root):
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for child in root.children_recursive:
        child.select_set(True)
    bpy.context.view_layer.objects.active = root


def asset_stats(root):
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    triangles = 0
    points = []
    meshes = 0
    for obj in root.children_recursive:
        if obj.type != "MESH":
            continue
        meshes += 1
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        mesh.calc_loop_triangles()
        triangles += len(mesh.loop_triangles)
        points.extend(obj.matrix_world @ Vector(corner) for corner in obj.bound_box)
        evaluated.to_mesh_clear()
    minimum = [min(point[index] for point in points) for index in range(3)] if points else [0, 0, 0]
    maximum = [max(point[index] for point in points) for index in range(3)] if points else [0, 0, 0]
    return {
        "meshes": meshes,
        "triangles": triangles,
        "bounds_min": minimum,
        "bounds_max": maximum,
        "anchors": [obj.get("export_name", obj.name) for obj in root.children_recursive if obj.type == "EMPTY"],
    }


studio = collection("_Studio")
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.04))
floor = finish(bpy.context.object, "PreviewFloor", M["floor"], studio)
bpy.ops.object.camera_add()
camera = bpy.context.object
camera.name = "PreviewCamera"
move_to(camera, studio)
camera.data.type = "ORTHO"
scene.camera = camera
for name, loc, energy, size in (
    ("Key", (4, -5, 8), 1200, 5),
    ("Fill", (-5, -2, 4), 800, 4),
    ("Rim", (2, 5, 6), 1200, 3),
):
    bpy.ops.object.light_add(type="AREA", location=loc)
    light = bpy.context.object
    light.name = name
    move_to(light, studio)
    light.data.energy = energy
    light.data.shape = "DISK"
    light.data.size = size
    light.rotation_euler = (Vector((0, 0, 0)) - light.location).to_track_quat("-Z", "Y").to_euler()


def render_preview(root, filename, target, ortho, floor_z=-0.04, resolution=384):
    scene.render.resolution_x = resolution
    scene.render.resolution_y = resolution
    scene.cycles.samples = 24
    target_vector = Vector(target)
    camera.location = target_vector + Vector((6, -8, 5))
    camera.rotation_euler = (target_vector - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.ortho_scale = ortho
    floor.location.z = floor_z
    scene.render.filepath = os.path.join(PREVIEW_DIR, filename)
    bpy.ops.render.render(write_still=True)


def export_asset(root, name):
    renames = []
    for obj in [root, *root.children_recursive]:
        desired = obj.get("export_name", obj.name)
        if obj.name == desired:
            continue
        original = obj.name
        conflict = bpy.data.objects.get(desired)
        conflict_original = None
        if conflict and conflict != obj:
            conflict_original = conflict.name
            conflict.name = desired + "_backup_" + str(len(renames))
        obj.name = desired
        renames.append((obj, original, conflict, conflict_original))
    select_hierarchy(root)
    path = os.path.join(FBX_DIR, name + ".fbx")
    try:
        bpy.ops.export_scene.fbx(
            filepath=path,
            use_selection=True,
            object_types={"EMPTY", "MESH"},
            use_mesh_modifiers=True,
            use_custom_props=True,
            axis_forward="-Z",
            axis_up="Y",
            add_leaf_bones=False,
        )
    finally:
        for obj, original, conflict, conflict_original in reversed(renames):
            obj.name = original
            if conflict and conflict_original:
                conflict.name = conflict_original
    return path


def make_cannon():
    coll = collection("Cannon")
    root = empty("Cannon", coll)
    root["asset_role"] = "Player cannon"
    cylinder("Base", (0, 0, 0.35), 1.45, 0.7, M["navy"], coll, root, vertices=12, bevel=0.08)
    cube("Carriage", (0, 0.25, 0.95), (2.3, 2.5, 0.75), M["blue"], coll, root, 0.14)
    for side in (-1, 1):
        cylinder("Wheel", (side * 1.35, 0.45, 0.75), 0.62, 0.32, M["gold"], coll, root, vertices=12, rot=(0, math.pi / 2, 0), bevel=0.04)
        cylinder("WheelHub", (side * 1.54, 0.45, 0.75), 0.22, 0.08, M["cyan"], coll, root, vertices=12, rot=(0, math.pi / 2, 0))
    pivot = empty("Cannon_Pivot", coll, root, (0, 0, 1.5))
    cylinder("Barrel", (0, -1.0, 0.25), 0.42, 3.1, M["blue"], coll, pivot, vertices=12, rot=(math.pi / 2, 0, 0), bevel=0.04)
    cube("BarrelShroud", (0, -0.75, 0.25), (0.95, 2.0, 0.9), M["navy"], coll, pivot, 0.12)
    cylinder("MuzzleBrake", (0, -2.65, 0.25), 0.56, 0.5, M["gold"], coll, pivot, vertices=12, rot=(math.pi / 2, 0, 0), bevel=0.04)
    cylinder("MuzzleGlow", (0, -2.93, 0.25), 0.34, 0.08, M["cyan"], coll, pivot, vertices=12, rot=(math.pi / 2, 0, 0))
    for side in (-1, 1):
        cube("EnergyStrip", (side * 0.5, -0.75, 0.28), (0.08, 1.35, 0.18), M["cyan"], coll, pivot, 0.03)
    empty("Cannon_Muzzle", coll, pivot, (0, -3.05, 0.25))
    return root, coll, (0, -0.6, 1.2), 6.2, -0.04


def egg_body(name, scale, mat, coll, root):
    obj = ico(name, (0, 0, 2.0 * scale), (1.25 * scale, 1.25 * scale, 2.05 * scale), mat, coll, root, subdivisions=3, smooth=False)
    for vertex in obj.data.vertices:
        normalized_z = vertex.co.z / (2.05 * scale)
        taper = 1 - 0.28 * max(0, normalized_z) - 0.08 * max(0, -normalized_z)
        vertex.co.x *= taper
        vertex.co.y *= taper
    return obj


def make_egg(layer):
    names = {1: ("ShellLayer_1", M["gold"], M["orange"]), 2: ("ShellLayer_2", M["ice_dark"], M["cyan"]), 3: ("ShellLayer_3", M["purple"], M["magenta"])}
    name, shell_mat, accent = names[layer]
    coll = collection(name)
    root = empty(name, coll)
    root["layer_index"] = layer
    scale = 1.0 - (layer - 1) * 0.13
    egg_body("EggShell", scale, shell_mat, coll, root)
    torus("EnergyBand", (0, 0, 1.55 * scale), 1.12 * scale, 0.055, accent, coll, root)
    for index in range(6):
        angle = index * math.tau / 6
        cube("ShellStud", (math.cos(angle) * 1.12 * scale, math.sin(angle) * 1.12 * scale, 1.55 * scale), (0.18, 0.18, 0.18), accent, coll, root, 0.03)
    if layer >= 2:
        tube("MainCrack", [(-0.65, -1.12, 2.75), (-0.35, -1.30, 2.15), (-0.55, -1.35, 1.65), (-0.10, -1.38, 1.10), (0.25, -1.25, 0.55)], 0.045, M["navy"], coll, root)
        tube("CrackBranchA", [(-0.35, -1.30, 2.15), (0.15, -1.34, 1.95), (0.45, -1.25, 1.55)], 0.035, M["navy"], coll, root)
        tube("CrackBranchB", [(-0.10, -1.38, 1.10), (-0.55, -1.25, 0.85), (-0.75, -1.10, 0.45)], 0.035, M["navy"], coll, root)
    if layer == 2:
        for index in range(5):
            angle = index * math.tau / 5
            ico("ShellFragment", (math.cos(angle) * 1.65, math.sin(angle) * 1.65, 0.65 + 0.2 * (index % 2)), (0.22, 0.18, 0.28), shell_mat, coll, root, subdivisions=1)
    if layer == 3:
        ico("CorePet", (0, 0, 1.45), (0.65, 0.65, 0.65), M["white"], coll, root, subdivisions=2, smooth=True)
        for side in (-1, 1):
            ico("CoreEye", (side * 0.22, -0.58, 1.55), (0.08, 0.05, 0.10), M["black"], coll, root, subdivisions=1)
        empty("Boss_CorePetAnchor", coll, root, (0, 0, 1.45))
        for index in range(4):
            angle = index * math.tau / 4
            cone("OpenShellShard", (math.cos(angle) * 1.25, math.sin(angle) * 1.25, 0.65), 0.35, 0.05, 1.1, shell_mat, coll, root, vertices=5, rot=(0.25 * math.sin(angle), 0.25 * math.cos(angle), angle))
    empty("Boss_WeakspotAnchor", coll, root, (0, -1.35 * scale, 2.0 * scale))
    return root, coll, (0, 0, 1.6), 5.4, -0.04


def make_pet(pet_id, body_mat, accent_mat, kind):
    coll = collection(pet_id)
    root = empty(pet_id, coll)
    root["asset_role"] = "Hatchable pet"
    root["element"] = kind
    ico("Body", (0, 0.15, 0.95), (0.82, 1.05, 0.62), body_mat, coll, root, subdivisions=2, smooth=True)
    ico("Chest", (0, -0.62, 1.0), (0.52, 0.42, 0.48), accent_mat, coll, root, subdivisions=2, smooth=True)
    ico("Head", (0, -0.90, 1.55), (0.62, 0.58, 0.58), body_mat, coll, root, subdivisions=2, smooth=True)
    cube("Snout", (0, -1.40, 1.40), (0.62, 0.45, 0.34), M["cream"], coll, root, 0.12)
    ico("Nose", (0, -1.66, 1.46), (0.12, 0.08, 0.09), M["black"], coll, root, subdivisions=1)
    eye_mat = M["magenta"] if kind == "Void" else M["black"]
    for side in (-1, 1):
        ico("Eye", (side * 0.24, -1.39, 1.72), (0.09, 0.055, 0.11), eye_mat, coll, root, subdivisions=2)
        ico("EyeGlint", (side * 0.24, -1.44, 1.77), (0.025, 0.02, 0.03), M["white"], coll, root, subdivisions=1)
        cone("Ear", (side * 0.40, -0.88, 2.08), 0.23, 0.0, 0.58, accent_mat, coll, root, vertices=4, rot=(0, side * 0.15, 0))
        for y in (-0.52, 0.62):
            cube("Leg", (side * 0.47, y, 0.43), (0.28, 0.32, 0.65), body_mat, coll, root, 0.08)
            cube("Paw", (side * 0.47, y - 0.10, 0.16), (0.34, 0.46, 0.22), accent_mat, coll, root, 0.07)
    tube("Tail", [(0, 0.95, 1.0), (0.35, 1.35, 1.25), (0.52, 1.42, 1.65)], 0.11, accent_mat, coll, root)
    if kind == "Starter":
        torus("Collar", (0, -0.68, 1.22), 0.46, 0.065, M["cyan"], coll, root)
        cube("Tag", (0, -1.10, 1.10), (0.22, 0.10, 0.25), M["gold"], coll, root, 0.04)
    elif kind == "Pyro":
        for loc, scale in (((0, -0.75, 2.25), (0.20, 0.20, 0.42)), ((-0.28, -0.65, 2.12), (0.15, 0.15, 0.30)), ((0.28, -0.65, 2.12), (0.15, 0.15, 0.30))):
            cone("Flame", loc, scale[0], 0, scale[2], M["orange"], coll, root, vertices=7)
        ico("TailFlame", (0.52, 1.42, 1.78), (0.20, 0.20, 0.35), M["yellow"], coll, root, subdivisions=1)
    elif kind == "Cryo":
        for side in (-1, 0, 1):
            cone("IceCrystal", (side * 0.35, 0.35, 1.75 + 0.12 * (side == 0)), 0.18, 0, 0.75, M["ice"], coll, root, vertices=6, rot=(0.15 * side, 0.2 * side, 0))
        cube("FrostCheek", (0.48, -1.25, 1.35), (0.16, 0.12, 0.22), M["ice"], coll, root, 0.03)
    elif kind == "Volt":
        vertices = [(-0.10, 0, 0.45), (0.18, 0, 0.45), (0.02, 0, 0.10), (0.25, 0, 0.10), (-0.15, 0, -0.45), (-0.03, 0, -0.05), (-0.25, 0, -0.05)]
        mesh_object("Bolt", vertices, [(0, 1, 2, 3, 4, 5, 6)], M["yellow"], coll, root, (0, -1.50, 1.85))
        ico("TailSpark", (0.52, 1.42, 1.78), (0.20, 0.20, 0.20), M["yellow"], coll, root, subdivisions=1)
    elif kind == "Crown":
        cylinder("CrownBase", (0, -0.90, 2.12), 0.40, 0.18, M["gold"], coll, root, vertices=10)
        for index in range(5):
            angle = index * math.tau / 5
            cone("CrownPoint", (math.cos(angle) * 0.30, -0.90 + math.sin(angle) * 0.30, 2.38), 0.11, 0, 0.42, M["gold"], coll, root, vertices=5)
        ico("CrownJewel", (0, -1.30, 2.15), (0.11, 0.07, 0.13), M["magenta"], coll, root, subdivisions=1)
    elif kind == "Void":
        for side in (-1, 1):
            cone("VoidHorn", (side * 0.48, -0.85, 2.18), 0.16, 0, 0.72, M["purple"], coll, root, vertices=6, rot=(0, side * 0.45, 0))
            vertices = [(0, 0, 0), (side * 0.95, 0.25, 0.45), (side * 0.75, 0.65, -0.15), (side * 0.20, 0.45, -0.35)]
            mesh_object("VoidWing", vertices, [(0, 1, 2, 3)], M["purple"], coll, root, (side * 0.55, 0.25, 1.25))
        for side in (-1, 0, 1):
            cone("VoidSpike", (side * 0.32, 0.45, 1.65), 0.14, 0, 0.55, M["magenta"], coll, root, vertices=5)
    return root, coll, (0, 0, 1.15), 4.6, -0.04


def make_cannon_pad():
    coll = collection("CannonPad")
    root = empty("CannonPad", coll)
    cylinder("PadBase", (0, 0, 0.25), 3.0, 0.5, M["navy"], coll, root, vertices=16, bevel=0.08)
    torus("PadGlow", (0, 0, 0.54), 2.55, 0.07, M["cyan"], coll, root)
    for index in range(4):
        angle = index * math.tau / 4
        cube("PadLight", (math.cos(angle) * 2.25, math.sin(angle) * 2.25, 0.65), (0.35, 0.35, 0.25), M["gold"], coll, root, 0.05)
    empty("PadSpawn", coll, root, (0, 0, 0.8))
    return root, coll, (0, 0, 0.4), 7.2, -0.04


def make_slot():
    coll = collection("PetSlot")
    root = empty("Slot_01", coll)
    cylinder("SlotBase", (0, 0, 0.15), 0.82, 0.3, M["navy"], coll, root, vertices=12, bevel=0.05)
    torus("SlotGlow", (0, 0, 0.34), 0.64, 0.055, M["purple"], coll, root)
    ico("SlotHologram", (0, 0, 0.85), (0.22, 0.22, 0.32), M["cyan"], coll, root, subdivisions=1)
    empty("PetAnchor", coll, root, (0, 0, 0.45))
    return root, coll, (0, 0, 0.55), 3.0, -0.04


def make_console():
    coll = collection("HatchConsole")
    root = empty("HatchConsole", coll)
    cube("ConsoleBase", (0, 0, 0.55), (1.8, 1.4, 1.1), M["navy"], coll, root, 0.16)
    cube("ConsoleScreen", (0, -0.68, 1.15), (1.45, 0.14, 0.72), M["cyan"], coll, root, 0.06, rot=(math.radians(18), 0, 0))
    ico("HologramEgg", (0, 0.05, 1.75), (0.38, 0.38, 0.52), M["gold"], coll, root, subdivisions=2)
    torus("HologramRing", (0, 0.05, 1.25), 0.55, 0.045, M["purple"], coll, root)
    empty("SubmittedEggAnchor", coll, root, (0, 0.05, 1.45))
    return root, coll, (0, 0, 1.0), 4.2, -0.04


def make_platform():
    coll = collection("StarterPlatform")
    root = empty("StarterPlatform", coll)
    cylinder("PlatformTop", (0, 0, 0), 5.0, 0.6, M["grass"], coll, root, vertices=16, bevel=0.08)
    cone("FloatingRock", (0, 0, -2.25), 4.8, 1.0, 4.2, M["rock"], coll, root, vertices=12)
    torus("PlatformGlow", (0, 0, 0.38), 4.45, 0.09, M["cyan"], coll, root)
    for index in range(8):
        angle = index * math.tau / 8
        cube("RailPost", (math.cos(angle) * 4.25, math.sin(angle) * 4.25, 0.95), (0.18, 0.18, 1.1), M["gold"], coll, root, 0.03)
    empty("SpawnAnchor", coll, root, (0, 0, 0.8))
    return root, coll, (0, 0, -0.5), 12.5, -4.5


assets = [
    (make_cannon(), "Cannon"),
    (make_egg(1), "ShellLayer_1"),
    (make_egg(2), "ShellLayer_2"),
    (make_egg(3), "ShellLayer_3"),
    (make_pet("StarterPup", M["green"], M["green_dark"], "Starter"), "StarterPup"),
    (make_pet("EmberPup", M["orange"], M["gold"], "Pyro"), "EmberPup"),
    (make_pet("FrostPup", M["ice_dark"], M["ice"], "Cryo"), "FrostPup"),
    (make_pet("VoltPup", M["gold"], M["navy"], "Volt"), "VoltPup"),
    (make_pet("CrownPup", M["cream"], M["red"], "Crown"), "CrownPup"),
    (make_pet("VoidPup", M["navy"], M["purple"], "Void"), "VoidPup"),
    (make_cannon_pad(), "CannonPad"),
    (make_slot(), "PetSlot"),
    (make_console(), "HatchConsole"),
    (make_platform(), "StarterPlatform"),
]

manifest = []
asset_collections = []
for index, ((root, coll, target, ortho, floor_z), name) in enumerate(assets):
    for other in bpy.data.collections:
        if other != studio:
            other.hide_render = other != coll
            other.hide_viewport = other != coll
    join_asset(root, coll)
    root["generator"] = "COLOSSUS HATCH procedural Blender starter pack"
    stats = asset_stats(root)
    fbx_path = export_asset(root, name)
    preview_name = name + ".png"
    render_preview(root, preview_name, target, ortho, floor_z)
    manifest.append({
        "name": name,
        "fbx": "fbx/" + name + ".fbx",
        "preview": "previews/" + preview_name,
        **stats,
    })
    row = index // 4
    column = index % 4
    root.location = ((column - 1.5) * 8, (row - 1.5) * 8, 0)
    coll.hide_render = True
    coll.hide_viewport = True
    asset_collections.append(coll)
    print("ASSET_OK", name, stats["triangles"], fbx_path)

for coll in asset_collections:
    coll.hide_render = False
    coll.hide_viewport = False

bpy.ops.object.select_all(action="DESELECT")
master_meshes = []
for coll in asset_collections:
    for obj in coll.objects:
        if obj.type == "MESH":
            obj.select_set(True)
            master_meshes.append(obj)
bpy.context.view_layer.objects.active = master_meshes[0]
bpy.ops.export_scene.fbx(
    filepath=os.path.join(FBX_DIR, "Starterpack_All_Meshes.fbx"),
    use_selection=True,
    object_types={"MESH"},
    use_mesh_modifiers=True,
    axis_forward="-Z",
    axis_up="Y",
    add_leaf_bones=False,
)

scene.render.resolution_x = 1200
scene.render.resolution_y = 900
scene.cycles.samples = 32
target = Vector((0, 0, 0))
camera.location = target + Vector((18, -24, 22))
camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.ortho_scale = 36
floor.location.z = -4.5
scene.render.filepath = os.path.join(PREVIEW_DIR, "Starterpack_Overview.png")
blend_path = os.path.join(OUTPUT_DIR, "ColossusHatch_P0_Starterpack.blend")
bpy.ops.wm.save_as_mainfile(filepath=blend_path)
bpy.ops.render.render(write_still=True)

with open(os.path.join(OUTPUT_DIR, "manifest.json"), "w", encoding="utf-8") as handle:
    json.dump({
        "generator": "assets/blender/generate_starter_pack.py",
        "blender_version": bpy.app.version_string,
        "units": "1 Blender unit is intended as 1 Roblox stud; verify scale during Studio import",
        "blender_forward_axis": "-Y",
        "master_fbx": "fbx/Starterpack_All_Meshes.fbx",
        "assets": manifest,
    }, handle, indent=2)

print("ASSET_GENERATION_COMPLETE", len(manifest), blend_path)
