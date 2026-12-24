"""O círculo do diário no peito do mago do cajado, inteiro: pintado por cima de cor.jpg, depois de afresco.py.
Fica à parte porque afresco.py sorteia tudo em ordem: um halo a mais lá dentro mudaria as outras pinturas.
Uso: python blender/casa/afresco_circulo.py <cor.jpg original> <saída>"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OURO = (206, 152, 66)
X, Y, RAIO = 236, 440, 74

im = Image.open(sys.argv[1]).convert("RGB")
r = np.random.default_rng(7)
G = 4
q = Image.new("L", ((RAIO * 2 + 20) * G,) * 2, 0)
d = ImageDraw.Draw(q)
o = q.width / 2
for k, w in ((1.0, 4), (.86, 2)):
    d.ellipse([o - RAIO * k * G, o - RAIO * k * G, o + RAIO * k * G, o + RAIO * k * G], outline=255, width=w * G)
for a in np.linspace(0, 2 * np.pi, 19)[:-1]:
    p = lambda u, v: (o + (RAIO * u * np.cos(a) - v * np.sin(a)) * G, o + (RAIO * u * np.sin(a) + v * np.cos(a)) * G)
    d.line([p(.87, 0), p(.98, 0)], fill=255, width=3 * G)
    if r.integers(2):
        d.line([p(.93, -5), p(.93, 5)], fill=255, width=2 * G)
q = q.resize((q.width // G,) * 2, Image.LANCZOS)
x0, y0 = X - q.width // 2, Y - q.height // 2
caixa = (x0, y0, x0 + q.width, y0 + q.height)
fundo = np.asarray(im.crop(caixa)).astype(float)
gasto = np.asarray(Image.fromarray(r.integers(0, 255, q.size[::-1], dtype=np.uint8)).filter(ImageFilter.GaussianBlur(2.2))).astype(float)
gasto = np.clip((gasto - gasto.mean()) / gasto.std() * .22 + .80, .25, 1)
# a mão fica na frente do círculo: a pele é clara e quase sem vermelho puro
claro = fundo.mean(axis=2)
pele = np.asarray(Image.fromarray(((claro > 118) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.GaussianBlur(1))).astype(float) / 255
m = np.asarray(q).astype(float) / 255 * gasto * .92 * (1 - pele)
sombra = .55 + .45 * claro / max(claro.max(), 1)
tinta = np.array(OURO, float)[None, None] * (.75 + .35 * sombra[..., None])
im.paste(Image.fromarray(np.clip(fundo * (1 - m[..., None]) + tinta * m[..., None], 0, 255).astype(np.uint8)), (x0, y0))
im.save(sys.argv[2], quality=95)
