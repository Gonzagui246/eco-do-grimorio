"""Confere se tudo o que importa numa região fica ao alcance de quem anda: python testes/confere_area.py aldeia [...]
Anda a partir da entrada só por onde a área livre (assets/environments/<região>/<região>.json) deixa e avisa o que ficou de fora."""
import json
import sys
import numpy as np

ALCANCE = 1.5
for nome in sys.argv[1:]:
    d = json.load(open("assets/environments/%s/%s.json" % (nome, nome), encoding="utf-8"))
    a = np.array(d["area"], float)
    x0, z0 = np.minimum(a[:, :2], a[:, 2:4]).min(0) - 4
    x1, z1 = np.maximum(a[:, :2], a[:, 2:4]).max(0) + 4
    h = .2
    X, Z = np.meshgrid(np.arange(x0, x1, h), np.arange(z0, z1, h), indexing="ij")
    fora = np.full(X.shape, 1e9)
    for ax, az, bx, bz, r in a[:, :5]:
        dx, dz = bx - ax, bz - az
        t = np.clip(((X - ax) * dx + (Z - az) * dz) / max(dx * dx + dz * dz, 1e-9), 0, 1)
        fora = np.minimum(fora, np.hypot(X - ax - dx * t, Z - az - dz * t) - r)
    livre = fora < 0
    i = lambda p: (int((p[0] - x0) / h), int((p[2] - z0) / h))
    visto = np.zeros_like(livre)
    ini = i(d["lugares"].get("entrada", [a[0, 0], 0, a[0, 1]]))
    pilha = [ini]
    visto[ini] = True
    while pilha:
        u, v = pilha.pop()
        for p, q in ((u + 1, v), (u - 1, v), (u, v + 1), (u, v - 1)):
            if 0 <= p < livre.shape[0] and 0 <= q < livre.shape[1] and livre[p, q] and not visto[p, q]:
                visto[p, q] = True
                pilha.append((p, q))
    P = np.column_stack([X[visto], Z[visto]])
    ruins = 0
    alvos = [("lugar " + n, p) for n, p in d["lugares"].items()]
    for k, l in d["extras"].items():
        if k in ("baus", "braseiros", "raizes"):
            alvos += [("%s %s" % (k, e[3]), e) for e in l]
    for n, p in alvos:
        m = np.hypot(P[:, 0] - p[0], P[:, 1] - p[2]).min()
        if m > ALCANCE:
            ruins += 1
            print("  %s: %s fica a %.1f m de onde se chega  (x %.1f, y %.1f no Blender)" % (nome, n, m, p[0] % 400 if p[0] % 400 < 200 else p[0] % 400 - 400, -p[2]))
    print("%s: %.0f m2 livres, %d de %d lugares fora do alcance" % (nome, visto.sum() * h * h, ruins, len(alvos)))
