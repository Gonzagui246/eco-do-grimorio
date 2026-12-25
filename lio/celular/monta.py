#!/usr/bin/env python3
"""Monta o jogo do celular: copia só o que ele usa para um projeto pequeno, com malhas e texturas reduzidas, e exporta a página.

  python3 lio/celular/monta.py <pasta de trabalho> --godot <godot 4.8> --modelo <web_nothreads_release.zip>

Precisa de tela (ou xvfb-run). O projeto lio/ já deve estar importado. Sai em <pasta>/pagina/: a página, o motor, o pacote de sempre em
pedaços e um arquivo por lugar (lugar_<nome>.bin), que o jogo baixa quando chega a vez dele (celular.gd).
usados.txt é a lista dos arquivos que o capítulo abre. Quando uma cena passar a usar outros, refaça-a: rode as etapas com
`strace -f -e trace=open,openat -o rastro.txt godot ... res://celular/Celular.tscn -- --historia` e passe os rastros em --rastros.
"""
import argparse, json, os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

LIO = Path(__file__).resolve().parent.parent
PEDACO = 24 << 20
LUGARES = ["aldeia", "montanha", "carvoaria", "lago", "mata", "breu"]
E, C = "environments/", "characters/"
PECAS = [[E + "aldeia/aldeia", E + "breu/breu", C + "criaturas/caminhante", C + "criaturas/bruto"],
         [E + "montanha/montanha", E + "mata/mata", E + "velho/velho", C + "criaturas/forjador", C + "criaturas/lebre"],
         [E + "arredores/arredores", E + "casa/casa", E + "casa/tampa", C + "sonho/mae_breu", C + "sonho/menino_breu"],
         [E + "lago/lago", E + "carvoaria/carvoaria", C + "lio/lio", C + "senhor/senhor", C + "luz/mago_luz"]]
A = argparse.ArgumentParser()
A.add_argument("pasta", type=Path)
A.add_argument("--godot", required=True)
A.add_argument("--modelo", required=True)
A.add_argument("--rastros", nargs="*", type=Path, help="refaz usados.txt com o que estas corridas abriram")
A.add_argument("--pula-recorte", action="store_true", help="usa as malhas que já estão em celular/gerado")
a = A.parse_args()
a.pasta = a.pasta.resolve()
proj, pagina, sai, lista = a.pasta / "projeto", a.pasta / "pagina", a.pasta / "exportado", LIO / "celular/usados.txt"
a.pasta.mkdir(parents=True, exist_ok=True)


def roda(*c, casa="casa", **k):
    (a.pasta / casa).mkdir(exist_ok=True)
    r = subprocess.run([*map(str, c)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env={**os.environ, "HOME": str(a.pasta / casa), **k})
    ruim = [l for l in r.stdout.splitlines() if re.search(r"SCRIPT ERROR|Parse Error|^ERROR|RECORTE", l)]
    print("\n".join(dict.fromkeys(ruim[:20])))
    return r


def recorta(i):
    tela = [] if os.environ.get("DISPLAY") else ["xvfb-run", "-a"]
    roda(*tela, a.godot, "--rendering-method", "gl_compatibility", "--audio-driver", "Dummy", "--path", LIO, "--resolution", "320x200", "res://celular/Recorta.tscn", casa=f"casa{i}", PECAS=",".join(PECAS[i]))


if not a.pula_recorte:
    with ThreadPoolExecutor(4) as p:
        list(p.map(recorta, range(len(PECAS))))
if a.rastros:
    abertos, crus = set(), set()
    for r in a.rastros:
        t = r.read_text(errors="ignore")
        abertos |= set(re.findall(r"\.godot/imported/([^\"]+)\"[^\n]*= \d", t))
        crus |= set(re.findall(r"/(assets/[^\"]+\.(?:ogv|tres|res))\"[^\n]*= \d", t))
    usados = {str(i.relative_to(LIO))[:-7] for i in (LIO / "assets").rglob("*.import")
              if any(n in abertos for n in re.findall(r"imported/([^\"]+)\"", i.read_text(errors="ignore")))}
    usados |= crus | {str(s.relative_to(LIO)) for s in (LIO / "assets/audio").glob("*.wav")}       # quais tocam depende do golpe
    lista.write_text("\n".join(sorted(usados)) + "\n")
usados = {u for u in lista.read_text().split("\n") if u and (LIO / u).exists()}
for g in (LIO / "scripts").rglob("*.gd"):       # sem estes o script nem compila
    usados |= {p for p in re.findall(r'preload\("res://(assets/[^"]+)"', g.read_text())}
usados -= {f"assets/environments/{n}/{n}.glb" for n in LUGARES}

# ------------------------------------------------------------------ o projeto pequeno
for p in ("assets", "regioes"):
    shutil.rmtree(proj / p, ignore_errors=True)
for p in ("scripts", "shaders", "resources", "textos", "scenes", "celular", "testes"):
    shutil.rmtree(proj / p, ignore_errors=True)
    shutil.copytree(LIO / p, proj / p, ignore=shutil.ignore_patterns("gerado", "monta.py"))


def lado(u):
    if "characters/" in u:
        return 512
    if "environments/" in u:
        return 512 if "cor" in Path(u).stem else 256
    return 1024


for u in sorted(usados):
    (proj / u).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(LIO / u, proj / u)
    imp = LIO / (u + ".import")
    if not imp.exists():
        continue
    t = imp.read_text()
    if 'importer="texture"' in t:
        t = re.sub(r"process/size_limit=\d+", f"process/size_limit={lado(u)}", t)
        if "assets/environments/" in u or "assets/characters/" in u:
            t = re.sub(r"compress/mode=\d", "compress/mode=2", t)
        t = re.sub(r"(?m)^(path[.\w]*|dest_files|metadata|uid)=.*\n?", "", t)
    elif 'importer="wav"' in t:
        t = re.sub(r"compress/mode=\d", "compress/mode=2", t)
    (proj / (u + ".import")).write_text(t)
for f in (LIO / "assets/environments").glob("*/*"):       # as tabelas que os lugares leem; sombra.dat só serve à qualidade alta
    if f.suffix in (".json", ".dat") and f.name != "sombra.dat" and f.parent.name not in ("jornada", "sonho"):
        (proj / f.parent.relative_to(LIO)).mkdir(parents=True, exist_ok=True)
        shutil.copy(f, proj / f.relative_to(LIO))
(proj / "regioes").mkdir()
for n in LUGARES:
    shutil.copy(LIO / f"celular/gerado/{n}.scn", proj / "regioes")
(proj / "lugares.json").write_text(json.dumps({f.stem: f.stat().st_size for f in (proj / "regioes").glob("*.scn")}))   # o navegador não diz o tamanho

g = (LIO / "project.godot").read_text()
g = g.replace("res://scenes/environments/Capitulo1.tscn", "res://celular/Celular.tscn").replace("window/size/mode=3\n", "").replace('"Forward Plus"', '"GL Compatibility"')
g = g.replace("textures/vram_compression/import_s3tc_bptc=true", 'textures/vram_compression/import_s3tc_bptc=false\ntextures/vram_compression/import_etc2_astc=true\nrenderer/rendering_method="gl_compatibility"\nrenderer/rendering_method.mobile="gl_compatibility"\nrenderer/rendering_method.web="gl_compatibility"')
g += "\n[input_devices]\n\npointing/emulate_mouse_from_touch=false\n"
(proj / "project.godot").write_text(g)
(proj / "export_presets.cfg").write_text(f'''[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="*.json,*.dat"
exclude_filter="regioes/*,testes/*,celular/recorta.gd,celular/Recorta.tscn,scenes/environments/PatioTeste.tscn"
export_path=""

[preset.0.options]
custom_template/release="{Path(a.modelo).resolve()}"
variant/thread_support=false
vram_texture_compression/for_desktop=false
vram_texture_compression/for_mobile=true
html/canvas_resize_policy=0
''')
roda(a.godot, "--headless", "--path", proj, "--import")
for grupo in PECAS:                             # as malhas reduzidas entram no lugar das que o Godot acabou de importar
    for peca in grupo:
        i = proj / f"assets/{peca}.glb.import"
        if i.exists():
            shutil.copy(LIO / f"celular/gerado/{Path(peca).name}.scn", proj / re.search(r'path="res://([^"]+)"', i.read_text())[1])

# ------------------------------------------------------------------ a página
shutil.rmtree(sai, ignore_errors=True)
sai.mkdir()
r = roda(a.godot, "--headless", "--path", proj, "--export-release", "Web", sai / "lio.html")
if not (sai / "lio.pck").exists():
    sys.exit(r.stdout[-3000:])
shutil.rmtree(pagina, ignore_errors=True)
pagina.mkdir()
dados = (sai / "lio.pck").read_bytes()
partes = [dados[i:i + PEDACO] for i in range(0, len(dados), PEDACO)]
for i, p in enumerate(partes):
    (pagina / f"dados_{i}.bin").write_bytes(p)
for n in LUGARES:
    shutil.copy(proj / f"regioes/{n}.scn", pagina / f"lugar_{n}.bin")
for f in sai.iterdir():
    if f.suffix in (".js", ".wasm"):
        shutil.copy(f, pagina)
h = (LIO / "celular/pagina.html").read_text()
h = h.replace("/*PARTES*/[]", json.dumps([[f"dados_{i}.bin", len(p)] for i, p in enumerate(partes)])).replace("/*WASM*/0", str((sai / "lio.wasm").stat().st_size))
(pagina / "index.html").write_text(h)
for f in sorted(pagina.iterdir()):
    print(f"{f.stat().st_size / 1e6:7.1f} MB  {f.name}")
