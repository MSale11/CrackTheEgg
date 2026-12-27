import bpy
import json
import os
import sys
from mathutils import Vector

OUTPUT_DIR = os.path.abspath(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "generated"))
with open(os.path.join(OUTPUT_DIR, "manifest.json"), encoding="utf-8") as handle:
    manifest = json.load(handle)

results = []
for asset in manifest["assets"]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    path = os.path.join(OUTPUT_DIR, asset["fbx"])
    bpy.ops.import_scene.fbx(filepath=path)
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    empties = [obj for obj in bpy.context.scene.objects if obj.type == "EMPTY"]
    names = {obj.name for obj in empties}
    missing = [name for name in asset["anchors"] if name not in names]
    assert meshes, asset["name"] + ": no mesh imported"
    assert not missing, asset["name"] + ": missing anchors " + repr(missing) + "; got " + repr(sorted(names))
    triangles = 0
    points = []
    for obj in meshes:
        obj.data.calc_loop_triangles()
        triangles += len(obj.data.loop_triangles)
        points.extend(obj.matrix_world @ Vector(corner) for corner in obj.bound_box)
    assert triangles > 0, asset["name"] + ": no triangles"
    assert points, asset["name"] + ": empty bounds"
    minimum = [min(point[index] for point in points) for index in range(3)]
    maximum = [max(point[index] for point in points) for index in range(3)]
    dimensions = [maximum[index] - minimum[index] for index in range(3)]
    assert all(0.01 < value < 100 for value in dimensions), asset["name"] + ": implausible dimensions " + repr(dimensions)
    result = {
        "name": asset["name"],
        "meshes": len(meshes),
        "triangles": triangles,
        "anchors": sorted(names),
        "dimensions": dimensions,
        "status": "passed",
    }
    results.append(result)
    print("FBX_OK", asset["name"], len(meshes), triangles, sorted(names), dimensions)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=os.path.join(OUTPUT_DIR, manifest["master_fbx"]))
master_meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
master_triangles = 0
for obj in master_meshes:
    obj.data.calc_loop_triangles()
    master_triangles += len(obj.data.loop_triangles)
expected_meshes = sum(asset["meshes"] for asset in manifest["assets"])
expected_triangles = sum(asset["triangles"] for asset in manifest["assets"])
assert len(master_meshes) == expected_meshes, "Master FBX mesh count mismatch"
assert master_triangles == expected_triangles, "Master FBX triangle count mismatch"
master_result = {"name": "Starterpack_All_Meshes", "meshes": len(master_meshes), "triangles": master_triangles, "status": "passed"}
print("FBX_OK Starterpack_All_Meshes", len(master_meshes), master_triangles)

with open(os.path.join(OUTPUT_DIR, "validation.json"), "w", encoding="utf-8") as handle:
    json.dump({"status": "passed", "assets": results, "master": master_result}, handle, indent=2)
print("FBX_VALIDATION_COMPLETE", len(results) + 1)
