# Poly Haven CC0 indirici: dokular (1k jpg: diff, nor_gl, arm), modeller (1k glTF + dokular), HDRI (2k hdr).
import json, os, sys, urllib.request
OUT = sys.argv[1]
TEX = ["cobblestone_floor_04", "asphalt_02", "rectangular_paving", "painted_plaster_wall", "grey_plaster",
       "plastered_stone_wall", "clay_roof_tiles", "brick_wall_001", "brown_planks_05", "green_metal_rust",
       "fabric_pattern_05", "concrete_floor_painted"]
MOD = ["street_lamp_01", "fire_hydrant", "metal_trash_can", "painted_wooden_bench", "wooden_crate_01",
       "plastic_crate_01", "wooden_barrels_01", "barrel_03", "propane_tank", "planter_box_01", "potted_plant_01",
       "concrete_road_barrier", "utility_box_01", "covered_car", "outdoor_table_chair_set_01", "rollershutter_door",
       "rollershutter_window_01", "food_apple_01", "bananas", "horse_statue_01", "water_manhole_cover", "trashbag"]
HDRI = ["palermo_square"]
UA = {"User-Agent": "godot-asset-fetch/1.0"}
def _open(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=UA))
def get(u):
    return json.load(_open("https://api.polyhaven.com/files/" + u))
def save(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if not os.path.exists(path):
        open(path, "wb").write(_open(url).read())
    return os.path.getsize(path)
tot = 0
for t in TEX:
    d = get(t)
    for key, suf in [("Diffuse", "diff"), ("nor_gl", "nor_gl"), ("arm", "arm")]:
        kk = key if key in d else "col_01"
        tot += save(d[kk]["1k"]["jpg"]["url"], f"{OUT}/tex/{t}/{t}_{suf}_1k.jpg")
for m in MOD:
    g = get(m)["gltf"]["1k"]["gltf"]
    tot += save(g["url"], f"{OUT}/models/{m}/{m}_1k.gltf")
    for rel, inc in g.get("include", {}).items():
        tot += save(inc["url"], f"{OUT}/models/{m}/{rel}")
for h in HDRI:
    tot += save(get(h)["hdri"]["2k"]["hdr"]["url"], f"{OUT}/hdri/{h}_2k.hdr")
print("toplam MB", round(tot / 1e6, 1))
