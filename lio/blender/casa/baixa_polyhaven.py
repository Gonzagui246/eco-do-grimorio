"""Baixa do Poly Haven (domínio público, CC0) as texturas e os objetos escaneados usados pela casa.

Só é preciso para refazer a casa no Blender; o jogo já vem com tudo pronto em assets/environments/casa.
"""
import http.client
import json
import os
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
AQUI = os.path.dirname(os.path.abspath(__file__))
PASTA = os.environ.get("LIO_POLYHAVEN", os.path.join(AQUI, "polyhaven"))
TEXTURAS = {
    "2k": ["old_stone_wall", "rough_plaster_broken", "rough_wood", "dark_wooden_planks", "weathered_brown_planks"],
    "1k": ["rock_boulder_dry", "burned_ground_01", "rust_coarse_01", "clay_plaster", "brown_leather", "hessian_230", "forest_ground_04", "rock_surface", "pine_bark", "forest_leaves_03",
           "stony_dirt_path", "jolcham_oak_bark_01", "thatch_roof_angled", "rock_pitted_mossy", "rock_08"]}
MODELOS = ["treasure_chest", "wicker_basket_01", "wooden_spoon", "fish_knife", "wooden_crate_01", "wine_barrel_01", "wooden_bucket_01", "wooden_broom", "wooden_axe",
           "wooden_lantern_01", "nettle_plant", "dry_branches_medium_01", "ornate_medieval_dagger", "rock_moss_set_02", "dead_tree_trunk", "tree_stump_01", "fern_02", "grass_medium_01", "shrub_02", "shrub_04",
           "single_root", "rusted_spade_01", "painted_wooden_bench",
           "pine_roots", "root_cluster_01", "dead_tree_trunk_02", "rock_moss_set_01", "periwinkle_plant", "weed_plant_02", "bark_debris_01", "wooden_bowl_01",
           # casa do velho
           "Rockingchair_01", "GothicCabinet_01", "wooden_bookshelf_worn", "wooden_stool_01", "round_wooden_table_01", "wooden_table_02", "spinning_wheel_01", "brass_candleholders",
           "wooden_candlestick", "brass_pot_01", "wooden_bowl_02", "wicker_basket_02", "vintage_grandfather_clock_01", "lantern_chandelier_01", "seadogs_compass",
           "book_encyclopedia_set_01", "carved_wooden_plate",
           # a jornada até o templo
           "mountainside", "namaqualand_cliff_01", "namaqualand_cliff_02", "rock_face_01", "rock_face_02", "boulder_01", "gothic_statue", "modular_wooden_pier", "modular_fort_01", "grass_medium_02", "old_bed_frame",
           "vintage_oil_lamp", "wooden_ladder", "large_castle_door", "marble_bust_01", "WoodenChair_01", "wooden_barrels_01"]


def pega(url, vezes=6):
    for k in range(vezes):
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=90).read()
        except (OSError, http.client.HTTPException) as e:        # rede lenta ou que trava: espera e tenta de novo
            if k == vezes - 1:
                raise
            print("de novo (%s): %s" % (e, url.rsplit("/", 1)[-1]), flush=True)
            time.sleep(5 * (k + 1))


def grava(par):
    url, arq = par
    if os.path.exists(arq) and os.path.getsize(arq):
        return
    os.makedirs(os.path.dirname(arq), exist_ok=True)
    d = pega(url)
    with open(arq, "wb") as f:
        f.write(d)


def lista():
    for res, ids in TEXTURAS.items():
        for i in ids:
            j = json.loads(pega("https://api.polyhaven.com/files/" + i))
            for k, n in (("Diffuse", "cor"), ("nor_gl", "normal"), ("arm", "orm"), ("Displacement", "altura")):
                yield j[k][res]["jpg"]["url"], os.path.join(PASTA, "texturas", i + "_" + res, n + ".jpg")
    for i in MODELOS:
        j = json.loads(pega("https://api.polyhaven.com/files/" + i))
        g = j["gltf"]["1k"]["gltf"]
        d = os.path.join(PASTA, "modelos", i)
        yield g["url"], os.path.join(d, i + ".gltf")
        for k, v in g["include"].items():
            if ".." not in k and not os.path.isabs(k):
                yield v["url"], os.path.join(d, k)
        if "Alpha" in j:
            yield j["Alpha"]["1k"]["png"]["url"], os.path.join(d, "textures", i + "_alpha_1k.png")


if __name__ == "__main__":
    with ThreadPoolExecutor(8) as p:
        n = len(list(p.map(grava, lista())))
    print(n, "arquivos em", PASTA)
    sys.exit(0)
