"""Monta a casa, calcula a luz rebatida por vértice e grava lio/assets/environments/casa/.

Uso: python exporta.py [amostras]
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import mathutils
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import base
import casa
from saida import assa, diz, grava_cena, junta, luz, prepara, primitivas, recebe_luz, suaviza, v2

AMOSTRAS = next((int(a) for a in sys.argv[1:] if a.isdigit()), 96)
obs, chamas = casa.monta()
obs.append(junta([o for o in bpy.data.objects if o.type == "MESH" and o not in obs], "casa_escaneados"))
diz("montada", {o.name: len(o.data.vertices) for o in obs})
prepara()
fogo = luz("POINT", (-2.42, casa.LAREIRA_Y, .46), 60, .10)
velas = [luz("POINT", (x, y, z + .035), 6, .02) for x, y, z in chamas]
lua = luz("SUN", (0, 0, 9), 2.0, .02)
lua.rotation_euler = mathutils.Vector(casa.LUA).to_track_quat("-Z", "Y").to_euler()
recebe_luz(obs)
R = assa(obs, [fogo], 0, {"INDIRECT"}, AMOSTRAS)
diz("fogo")
B = assa(obs, velas, 0, {"DIRECT", "INDIRECT"}, AMOSTRAS // 2)
diz("velas")
G1 = assa(obs, [lua], 0, {"INDIRECT"}, AMOSTRAS)
diz("lua")
G2 = assa(obs, [], .5, {"DIRECT", "INDIRECT"}, AMOSTRAS)
diz("ceu")
g = {}
for o in obs:
    l = {"R": R[o.name], "G": G1[o.name] + G2[o.name], "B": B[o.name]}
    # do lado de fora o céu é aberto: menos ganho, senão a noite vira dia
    p = np.zeros(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", p)
    p = np.abs(p.reshape(-1, 3)[:, :2]).max(1)
    l["G"] = l["G"] * (1 - .76 * base.suave(3.12, 3.22, p))
    # quinas soltas do telhado e da chaminé recebiam luz demais e cintilavam
    l["G"] = np.where((p > 3.15) | (o.name == "casa_telhado"), np.minimum(l["G"], .066), l["G"])
    if o.name == "casa_telhado":
        l["R"], l["B"] = np.minimum(l["R"], .013), np.minimum(l["B"], .045)
    l = {k: suaviza(o, v) for k, v in l.items()}
    l["R"], l["G"] = l["R"] * 4, l["G"] * 2
    g[o.name] = primitivas(o, l)
grava_cena("casa", g, obs, {"chamas": [v2(c) for c in chamas], "furo": [round(float(v), 3) for v in (*casa.furo_real, *casa.FURO[2:])], "lua": v2(casa.LUA)})
import porta  # noqa: E402
porta.separa()
