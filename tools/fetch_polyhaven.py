"""
Poly Haven (CC0) -oos lab-iin bodit model, texture tatna (1k = huuchin utsand tohirson).
Ajilluulah:  python3 tools/fetch_polyhaven.py
Hadgalah gazar: game/assets/polyhaven/models/<ner>/ , game/assets/polyhaven/textures/<ner>/
Lits: CC0 (https://polyhaven.com/license) - public repo-d ch tavij bolno.
"""
import json
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "game" / "assets" / "polyhaven"
API = "https://api.polyhaven.com/files/"
UA = {"User-Agent": "EduIsland-student-project"}

# lab-d heregtei model-uud
MODELS = [
    "bunsen_burner", "industrial_microscope", "standing_chalkboard_01", "metal_stool_01",
    "wall_clock", "mounted_fluorescent_lights", "potted_plant_01", "drawer_cabinet",
    "measuring_tape_01", "circuit_board", "clipboard", "desk_lamp_arm_01",
    "book_encyclopedia_set_01", "lightbulb_01", "wooden_bookshelf_worn",
]
# shal, hana, shireenii oroi, mod
TEXTURES = ["terrazzo_tiles", "white_plaster_02", "granite_tile_02", "wood_table_001"]

# Dulaanii aral (uvliin zuslan) + dulaanii lab: python3 tools/fetch_polyhaven.py dulaan
SETS = {
    "dulaan": {
        "models": [
            "pine_tree_01", "fir_tree_01", "fir_sapling", "rock_moss_set_01", "boulder_01",
            "tree_stump_01", "wooden_axe", "wooden_bucket_01", "Barrel_01", "stone_fire_pit",
            "Lantern_01", "wooden_crate_01", "barrel_stove", "pot_enamel_01",
            "vintage_electric_kettle", "modified_thermos", "electric_stove", "garden_gloves_01",
        ],
        "textures": ["snow_02", "rocky_terrain_02", "forest_ground_04", "wood_cabinet_worn_long"],
    },
}
TEX_MAPS = {"Diffuse": "diff", "nor_gl": "nor_gl", "Rough": "rough"}


def get_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
        return json.loads(r.read())


def download(url, dest: Path):
    if dest.exists() and dest.stat().st_size > 0:
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r:
        dest.write_bytes(r.read())


def main():
    import sys
    global MODELS, TEXTURES
    if len(sys.argv) > 1:
        st = SETS[sys.argv[1]]
        MODELS, TEXTURES = st["models"], st["textures"]
    total = 0
    for name in MODELS:
        g = get_json(API + name)["gltf"]["1k"]["gltf"]
        d = ROOT / "models" / name
        download(g["url"], d / f"{name}.gltf")
        for rel, info in g.get("include", {}).items():
            download(info["url"], d / rel)
            total += info.get("size", 0)
        print("model OK:", name)
    for name in TEXTURES:
        f = get_json(API + name)
        for key, short in TEX_MAPS.items():
            info = f[key]["1k"]["jpg"]
            download(info["url"], ROOT / "textures" / name / f"{name}_{short}_1k.jpg")
            total += info.get("size", 0)
        print("texture OK:", name)
    with open(ROOT / "LICENSE.md", "a", encoding="utf-8") as f:
        f.write("Eh survalj: Poly Haven (https://polyhaven.com), lits CC0 (https://polyhaven.com/license).\n"
                "Models: " + ", ".join(MODELS) + "\nTextures: " + ", ".join(TEXTURES) + "\n")
    print(f"\nDuuslaa. Oiroltsoogoor {total / 1e6:.0f} MB -> {ROOT}")


if __name__ == "__main__":
    main()
