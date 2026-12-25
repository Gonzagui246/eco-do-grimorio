#!/usr/bin/env python3
"""Monta a prova do celular: copia só o que a cena usa para um projeto pequeno, reduz as texturas e exporta para navegador.

  python3 lio/celular/monta.py <pasta de trabalho> --godot <godot 4.8> --modelo <web_nothreads_release.zip>

Precisa de Linux com strace e tela (ou xvfb-run). O projeto lio/ já deve estar importado. Sai em <pasta>/pagina/.
O pacote de dados é cortado em pedaços de 24 MB, que a página junta (pagina.html).
"""
import argparse, json, os, re, shutil, subprocess, sys
from pathlib import Path

LIO = Path(__file__).resolve().parent.parent
PEDACO = 24 << 20
A = argparse.ArgumentParser()
A.add_argument("pasta", type=Path)
A.add_argument("--godot", required=True)
A.add_argument("--modelo", required=True)
A.add_argument("--so-exporta", action="store_true", help="usa a lista de arquivos da última vez")
a = A.parse_args()
a.pasta = a.pasta.resolve()
proj, pagina, lista = a.pasta / "projeto", a.pasta / "pagina", a.pasta / "usados.txt"
a.pasta.mkdir(parents=True, exist_ok=True)
casa = {**os.environ, "HOME": str(a.pasta / "casa")}
Path(casa["HOME"]).mkdir(exist_ok=True)
tela = [] if os.environ.get("DISPLAY") else ["xvfb-run", "-a", "-s", "-screen 0 480x270x24"]


def roda(*c, **k):
    r = subprocess.run([*map(str, c)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env={**casa, **k})
    ruim = [l for l in r.stdout.splitlines() if re.search(r"SCRIPT ERROR|Parse Error|^ERROR", l)]
    print("\n".join(dict.fromkeys(ruim[:12])))
    return r


leve = [a.godot, "--rendering-method", "gl_compatibility", "--path", LIO, "--resolution", "480x270"]
if not a.so_exporta:
    print(re.findall("RECORTE.*", roda(*tela, *leve, "res://celular/Recorta.tscn").stdout))
    rastro = a.pasta / "rastro.txt"
    roda(*tela, "strace", "-f", "-e", "trace=open,openat", "-o", rastro, *leve, "--fixed-fps", "12", "--quit-after", "600", "res://celular/Celular.tscn", ROBO="1")
    abertos = set(re.findall(r"\.godot/imported/([^\"]+)\"[^\n]*= \d", rastro.read_text(errors="ignore")))
    usados = set()
    for i in (LIO / "assets").rglob("*.import"):
        if any(n in abertos for n in re.findall(r"imported/([^\"]+)\"", i.read_text(errors="ignore"))):
            usados.add(str(i.relative_to(LIO))[:-7])
    # sons entram todos: quais tocam depende do golpe
    usados |= {str(s.relative_to(LIO)) for s in (LIO / "assets/audio").glob("*.wav")}
    for g in (LIO / "scripts").rglob("*.gd"):
        usados |= {p for p in re.findall(r'preload\("res://(assets/[^"]+)"', g.read_text())}
    lista.write_text("\n".join(sorted(usados)))

shutil.rmtree(proj / "assets", ignore_errors=True)
for p in ("scripts", "shaders", "resources", "textos", "scenes", "celular"):
    shutil.rmtree(proj / p, ignore_errors=True)
    shutil.copytree(LIO / p, proj / p)
SEM_SOM = ("mae_", "ninar", "gritaria", "sonho")
for u in lista.read_text().split("\n"):
    if Path(u).name.startswith(SEM_SOM) or not (LIO / u).exists():
        continue
    (proj / u).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(LIO / u, proj / u)
    imp = LIO / (u + ".import")
    if not imp.exists():
        continue
    t = imp.read_text()
    if 'importer="texture"' in t:
        lado = 512 if "characters/" in u or "cor" in Path(u).stem else 256
        t = re.sub(r"process/size_limit=\d+", f"process/size_limit={lado}", t)
        if "assets/environments/" in u or "assets/characters/" in u:
            t = re.sub(r"compress/mode=\d", "compress/mode=2", t)
    elif 'importer="wav"' in t:
        t = re.sub(r"compress/mode=\d", "compress/mode=2", t)
    t = re.sub(r"(?m)^(path[.\w]*|dest_files|metadata|uid)=.*\n?", "", t) if 'importer="texture"' in t else t
    (proj / (u + ".import")).write_text(t)
for n in ("aldeia", "arredores"):
    d = proj / "assets/environments" / n
    d.mkdir(parents=True, exist_ok=True)
    for f in (LIO / "assets/environments" / n).glob("*"):
        if f.name in (n + ".json", "copias.dat") and not (n == "arredores" and f.suffix == ".dat"):
            shutil.copy(f, d)
    (d / (n + ".glb")).unlink(missing_ok=True)
    (d / (n + ".glb.import")).unlink(missing_ok=True)

g = (LIO / "project.godot").read_text()
g = g.replace("res://scenes/environments/Capitulo1.tscn", "res://celular/Celular.tscn").replace("window/size/mode=3\n", "")
g = g.replace("window/size/viewport_width=1600", "window/size/viewport_width=844").replace("window/size/viewport_height=900", "window/size/viewport_height=390")
g = g.replace('window/stretch/mode="canvas_items"', 'window/stretch/mode="disabled"').replace('"Forward Plus"', '"GL Compatibility"')
g = g.replace("textures/vram_compression/import_s3tc_bptc=true", 'textures/vram_compression/import_s3tc_bptc=false\ntextures/vram_compression/import_etc2_astc=true\nrenderer/rendering_method="gl_compatibility"\nrenderer/rendering_method.mobile="gl_compatibility"\nrenderer/rendering_method.web="gl_compatibility"')
g += "\n[input_devices]\n\npointing/emulate_mouse_from_touch=false\n"
(proj / "project.godot").write_text(g)
(proj / "export_presets.cfg").write_text(f'''[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="*.json,*.dat"
exclude_filter="celular/recorta.gd,celular/Recorta.tscn,scenes/environments/*"
export_path=""

[preset.0.options]
custom_template/release="{Path(a.modelo).resolve()}"
variant/thread_support=false
vram_texture_compression/for_desktop=false
vram_texture_compression/for_mobile=true
html/canvas_resize_policy=0
''')
roda(a.godot, "--headless", "--path", proj, "--import")
sai = a.pasta / "exportado"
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
for f in sai.iterdir():
    if f.suffix in (".js", ".wasm"):
        shutil.copy(f, pagina)
h = (LIO / "celular/pagina.html").read_text()
h = h.replace("/*PARTES*/[]", json.dumps([[f"dados_{i}.bin", len(p)] for i, p in enumerate(partes)])).replace("/*WASM*/0", str((sai / "lio.wasm").stat().st_size))
(pagina / "index.html").write_text(h)
for f in sorted(pagina.iterdir()):
    print(f"{f.stat().st_size / 1e6:7.1f} MB  {f.name}")
