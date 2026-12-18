# Gera os efeitos sonoros do jogo por síntese (sem arquivos de terceiros, livres de direitos).
# Uso: python gerar_sons.py   -> godot/assets/audio/*.wav (mono, 22 kHz, 16 bits)
import math, os, random, struct, wave
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True); SR = 22050; random.seed(5)

def som(nome, dur, f):
    """f(t, k) -> amostra; k vai de 0 a 1. Entrada e saída suaves para não estalar."""
    n = int(SR*dur); d = [f(i/SR, i/n)*min(1, i/60)*min(1, (n-i)/200) for i in range(n)]
    pico = max(1e-6, max(map(abs, d)))
    with wave.open(os.path.join(OUT, nome+'.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(x/pico*26000)) for x in d))

class Osc:
    """oscilador com frequência variável"""
    def __init__(s): s.p = 0
    def __call__(s, f): s.p += 2*math.pi*f/SR; return math.sin(s.p)
class Ruido:
    """ruído com passa-baixa simples; c entre 0 (abafado) e 1 (aberto)"""
    def __init__(s): s.v = 0
    def __call__(s, c): s.v += (random.uniform(-1, 1)-s.v)*c; return s.v

a, b, r = Osc(), Osc(), Ruido()
som('arcano', .32, lambda t, k: (a(900-520*k+60*math.sin(t*70))*.6+b(1350-700*k)*.25+r(.5)*.35*(1-k))*(1-k)**1.6)
a, r = Osc(), Ruido()
som('impacto', .28, lambda t, k: (a(420*(1-k)+120)*.6+r(.35)*.9)*(1-k)**3)
a, b, r, q = Osc(), Osc(), Ruido(), Ruido()
som('explosao', .95, lambda t, k: (a(130*(1-k)**2+38)*1.0+b(520*(1-k)+90)*.22+r(.12)*1.6+q(.6)*.35*(1-k)**4)*(1-k)**2.2)
r, a = Ruido(), Osc()
som('fogo', .42, lambda t, k: (r(.22+.3*(1-k))*1.2+a(300-160*k)*.25)*math.sin(min(1, k*6)*math.pi/2)*(1-k)**1.5)
a = Osc()
som('falha', .2, lambda t, k: a(190-60*k)*(1 if int(t*60) % 2 else .3)*(1-k)**1.5)
r = Ruido()
som('esquiva', .3, lambda t, k: r(.08+.4*math.sin(k*math.pi))*math.sin(k*math.pi)**1.5)
a, r = Osc(), Ruido()
som('pulo', .18, lambda t, k: (a(180+170*k)*.4+r(.2)*.5)*(1-k)**1.5)
r = Ruido()
som('passo', .12, lambda t, k: r(.15)*(1-k)**3)
a, r = Osc(), Ruido()
som('dano', .3, lambda t, k: (a(210-110*k)*.8+r(.25)*.8)*(1-k)**2)
a = Osc(); r = Ruido()
som('gosma_dano', .2, lambda t, k: (a(260+240*math.sin(k*9))*.7+r(.2)*.4)*(1-k)**1.8)
a, r = Osc(), Ruido()
som('gosma_golpe', .42, lambda t, k: (a(110*(1-k)+45)+r(.1)*1.5)*(1-k)**2.4)
a, r = Osc(), Ruido()
som('gosma_morte', .55, lambda t, k: (a(330-260*k+70*math.sin(t*55))*.7+r(.3)*.5*(1-k))*(1-k)**1.4)
notas = [523, 659, 784, 1047]; os_ = [Osc() for _ in notas]
som('aprender', 1.5, lambda t, k: sum(o(f)*max(0, 1-(t-i*.13)/1.1)**2 if t > i*.13 else 0*o(0) for i, (o, f) in enumerate(zip(os_, notas))))
# combate corpo a corpo, escudo, atordoar, finalização, mini-chefe e portas de raiz
r = Ruido(); a = Osc()
som('corte', .2, lambda t, k: (r(.15+.5*math.sin(k*math.pi))+a(700-420*k)*.12)*math.sin(k*math.pi)**2)
r = Ruido(); a = Osc()
som('golpe_ar', .32, lambda t, k: (r(.05+.3*math.sin(k*math.pi))*1.6+a(340-220*k)*.16)*math.sin(k*math.pi)**2)
a, r = Osc(), Ruido()
som('golpe_leve', .2, lambda t, k: (a(260*(1-k)+90)*.8+r(.5)*.9*(1-k)**3)*(1-k)**2.5)
a, r, q = Osc(), Ruido(), Ruido()
som('golpe_pesado', .42, lambda t, k: (a(150*(1-k)**2+48)*1.1+r(.15)*1.3+q(.7)*.5*(1-k)**6)*(1-k)**2.3)
a, b, r = Osc(), Osc(), Ruido()
som('escudo', .3, lambda t, k: (a(340)*.5+b(517)*.35+r(.4)*.6*(1-k)**4)*(1-k)**3)
a, b = Osc(), Osc()
som('tonto', .6, lambda t, k: (a(880+90*math.sin(t*40))*.5+b(1320+120*math.sin(t*33))*.3)*(1-k)**1.5)
a, b, r = Osc(), Osc(), Ruido()
som('finaliza', .8, lambda t, k: (a(95*(1-k)+40)*1.1+b(620+500*k)*.2*(1-k)+r(.2)*1.3*(1-k)**2)*(1-k)**1.7)
a, b, r = Osc(), Osc(), Ruido()
som('rugido', 1.5, lambda t, k: (a(74+18*math.sin(t*23)-20*k)+b(111+25*math.sin(t*31))*.6+r(.1)*2.2)*math.sin(k*math.pi)**.7)
r = Ruido(); a = Osc()
som('porta', 1.1, lambda t, k: (r(.06)*2.5+a(60+30*math.sin(t*50))*.5)*(.4+.6*abs(math.sin(t*19)))*math.sin(k*math.pi)**.6)
print('OK', len(os.listdir(OUT)), 'arquivos em assets/audio')
