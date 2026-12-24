"""Mistura o som do sonho num arquivo só, com os tempos de scripts/historia/sonho.gd.
Uso: python som_sonho.py saida.wav"""
import sys, wave
from pathlib import Path
import numpy as np

SONS = Path(__file__).parent.parent / "assets" / "audio"
HZ = 48000
OCO, VAI, FIM = 8.6, 30.2, 39.0
N = int(FIM * HZ)
t = np.arange(N) / HZ


def le(nome, ritmo=1.0):
    with wave.open(str(SONS / (nome + ".wav"))) as w:
        a = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, w.getnchannels()).mean(1) / 32768.0
        hz = w.getframerate() * ritmo
    return np.interp(np.arange(int(len(a) * HZ / hz)) * hz / HZ, np.arange(len(a)), a)


def curva(*pontos):
    """Volume em dB ao longo do tempo."""
    x, y = zip(*pontos)
    return 10 ** (np.interp(t, x, y) / 20)


mix = np.zeros(N)
for nome, vol in {
    "incendio": curva((0, -40), (1.5, -9), (OCO - .3, -9), (OCO + 1.2, -17), (FIM, -17)),
    "passos": curva((0, -26), (4.5, -6), (OCO - .1, -6), (OCO + .1, -70), (VAI, -70), (VAI + .1, -12), (VAI + 4, -40), (VAI + 5, -80)),
    "coracao": curva((OCO - .1, -80), (OCO + .5, -24), (OCO + 20, -14), (VAI + 3, -12), (VAI + 3.6, -5), (FIM, -5)),
    "respira": curva((OCO - .1, -80), (OCO + .5, -15), (VAI + 4, -15), (VAI + 4.3, -34), (VAI + 6.6, -34), (VAI + 7.2, -11), (FIM, -11)),
}.items():
    mix += np.resize(le(nome), N) * vol
for nome, quando, db, ritmo in (("ninar", OCO + .8, -13, 1), ("rosnado", OCO + 4.3, -16, .8), ("rosnado", OCO + 16.2, -9, .9),
                                ("rosnado", VAI + 3.9, 0, .7), ("estranho", VAI + 4.6, -4, 1)):
    a = le(nome, ritmo) * 10 ** (db / 20)
    i = int(quando * HZ)
    mix[i:i + len(a)] += a[:N - i]

mix *= np.clip((FIM - t) / .5, 0, 1)
mix = np.tanh(mix * .75 / np.quantile(np.abs(mix), .999))
with wave.open(sys.argv[1], "wb") as w:
    w.setparams((1, 2, HZ, 0, "NONE", ""))
    w.writeframes((mix * 32000).astype(np.int16).tobytes())
