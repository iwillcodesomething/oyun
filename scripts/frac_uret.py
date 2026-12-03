# Önceden parçalanmış (pre-fractured) CC0 varlık üretici. Blender 4.0, Cell Fracture.
# Çıktı: her dosyada parçalar ayrı nesne; köken korunur (parça köşeleri ana nesne uzayında).
import bpy, bmesh, random, sys, os, addon_utils
from mathutils import Vector
addon_utils.enable("object_fracture_cell")
OUT = "/tmp/claude-0/frac/out"
os.makedirs(OUT, exist_ok=True)

def temizle():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable("object_fracture_cell")

def ic_malzeme(ob):
    m = bpy.data.materials.get("ic") or bpy.data.materials.new("ic")
    ob.data.materials.append(m)
    return len(ob.data.materials) - 1

def tohum_noktalar(ob, n, seed, merkez=None, yay=None):
    random.seed(seed)
    bb = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    mn = Vector((min(v.x for v in bb), min(v.y for v in bb), min(v.z for v in bb)))
    mx = Vector((max(v.x for v in bb), max(v.y for v in bb), max(v.z for v in bb)))
    me = bpy.data.meshes.new("pts")
    bm = bmesh.new()
    for i in range(n):
        bm.verts.new((random.uniform(mn.x, mx.x), random.uniform(mn.y, mx.y), random.uniform(mn.z, mx.z)))
    bm.to_mesh(me)
    p = bpy.data.objects.new("pts", me)
    bpy.context.scene.collection.objects.link(p)
    p.parent = ob
    p.matrix_parent_inverse = ob.matrix_world.inverted()
    return p

def kir(ob, n, seed):
    mi = ic_malzeme(ob)
    pts = tohum_noktalar(ob, n, seed)
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.add_fracture_cell_objects(source={'VERT_CHILD'}, source_limit=n, source_noise=0.0,
        cell_scale=(1, 1, 1), recursion=0, use_smooth_faces=False, use_sharp_edges=True,
        use_data_match=True, use_island_split=True, margin=0.001, material_index=mi,
        use_interior_vgroup=False, use_recenter=False, use_remove_original=True,
        collection_name="", use_debug_points=False, use_debug_redraw=False)
    for o in list(bpy.data.objects):
        if o.name.startswith("pts"):
            bpy.data.objects.remove(o)

def disa(ad):
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{ad}.glb", export_format='GLB', export_apply=True, export_yup=True)

def kutu(w, d, h):
    bpy.ops.mesh.primitive_cube_add(size=1)
    ob = bpy.context.active_object
    ob.scale = (w, d, h)
    bpy.ops.object.transform_apply(scale=True)
    m = bpy.data.materials.new("dis")
    ob.data.materials.append(m)
    return ob

# 1) Duvar paneli 1.5 (gen) × 0.3 (derinlik) × 1.5 (yük) — Godot'ta X, Z, Y
for v in range(3):
    temizle()
    ob = kutu(1.5, 0.3, 1.5)
    kir(ob, 9, 11 + v)
    disa(f"panel_duvar_{v}")

# 2) Pencereli panel: ortada 0.8×0.9 boşluk
for v in range(2):
    temizle()
    ob = kutu(1.5, 0.3, 1.5)
    bpy.ops.mesh.primitive_cube_add(size=1)
    hole = bpy.context.active_object
    hole.scale = (0.8, 1.0, 0.9)
    hole.location = (0, 0, 0.05)
    md = ob.modifiers.new("b", 'BOOLEAN'); md.operation = 'DIFFERENCE'; md.object = hole
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.data.objects.remove(hole)
    kir(ob, 8, 21 + v)
    disa(f"panel_pencere_{v}")

def gltf_birlestir(path):
    temizle()
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes: o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1: bpy.ops.object.join()
    ob = bpy.context.active_object
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for o in list(bpy.context.scene.objects):
        if o != ob: bpy.data.objects.remove(o)
    return ob

C = "/tmp/claude-0/cc0/models"
ob = gltf_birlestir(f"{C}/covered_car/covered_car_1k.gltf"); kir(ob, 10, 31); disa("araba_kirik")
ob = gltf_birlestir(f"{C}/covered_car/covered_car_1k.gltf"); disa("araba_butun")
ob = gltf_birlestir(f"{C}/horse_statue_01/horse_statue_01_1k.gltf"); kir(ob, 14, 41); disa("heykel_kirik")

# 3) Tank (OpenGameArt Panzer III, CC0) → glb
temizle()
bpy.ops.wm.open_mainfile(filepath="/tmp/claude-0/tank/pzIIIs.blend")
print("TANK nesneler:", [(o.name, o.type, tuple(round(x, 2) for x in o.dimensions)) for o in bpy.context.scene.objects])
bpy.ops.export_scene.gltf(filepath=f"{OUT}/tank.glb", export_format='GLB', export_apply=True, export_yup=True)
print("BITTI")
