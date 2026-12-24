"""Corta e junta o trailer. Uso: python testes/monta_trailer.py saida.mp4 bruto.avi filmagem.log [outro.avi outro.log…]   (um plano refilmado vale no lugar do antigo)
Lê as linhas "PLANO nome primeiro último" que testes/trailer.gd escreve, corta cada plano, ajusta a luz, põe faixas de cinema, frases e título."""
import os, re, subprocess, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
FONTE = os.path.join(AQUI, '..', 'assets', 'fontes')
Q = 30
FAIXA = 0.128                                      # altura de cada faixa preta, em partes da tela (2,39:1)

# plano, primeiro quadro, quantos quadros, claridade, contraste, quanto dura a passagem para ele (0 = corte seco), frase
CORTE = [
    ('casa', 6, 140, 1.34, 1.04, 0, 'Um homem que só queria silêncio.'),
    ('lenha', 0, 66, 1.12, 1.03, .5, ''),
    ('lareira', 0, 104, 1.05, 1.05, .5, ''),
    ('campo_frente', 0, 88, 1.16, 1.04, .7, ''),
    ('campo', 0, 104, 1.18, 1.04, .5, ''),
    ('luz', 6, 122, 1.04, 1.02, .8, 'Uma luz que sabe o nome dele.'),
    ('templo', 4, 100, 1.08, 1.03, .7, ''),
    ('fogo', 8, 80, 1.02, 1.02, .4, ''),
    ('aldeia', 4, 124, 1.36, 1.10, .9, 'Um vale que a sombra esvaziou.'),
    ('sombras', 0, 72, 1.12, 1.05, .4, ''),
    ('puxa', 0, 46, 1.24, 1.05, 0, ''),
    ('maos', 0, 64, 1.12, 1.05, 0, ''),
    ('cajado', 2, 72, 1.05, 1.03, 0, ''),
    ('feitico_maos', 0, 50, 1.06, 1.03, 0, ''),
    ('feitico_cajado', 2, 76, 1.04, 1.03, 0, ''),
    ('forja', 0, 104, 1.02, 1.03, .3, ''),
    ('mestre', 0, 160, 1.08, 1.04, 0, ''),
    ('gigante_b', 6, 102, 1.05, 1.02, .5, ''),
    ('gigante_c', 0, 168, 1.05, 1.02, 0, ''),
]


def fonte(nome, tam):
    return ImageFont.truetype(os.path.join(FONTE, 'eb-garamond-latin-%s.woff2' % nome), tam)


def frase(texto, larg, alt, para):
    k = alt / 1080
    im = Image.new('RGBA', (larg, alt), (0, 0, 0, 0))
    f = fonte('400-italic', int(46 * k))
    w = ImageDraw.Draw(im).textlength(texto, font=f)
    p = ((larg - w) / 2, alt * (1 - FAIXA) - 104 * k)
    s = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ImageDraw.Draw(s).text(p, texto, font=f, fill=(0, 0, 0, 255))
    s = s.filter(ImageFilter.GaussianBlur(7 * k))
    im = Image.alpha_composite(Image.alpha_composite(im, s), s)
    ImageDraw.Draw(im).text(p, texto, font=f, fill=(236, 226, 204, 255))
    im.save(para)


def titulo(larg, alt, para):
    k = alt / 1080
    im = Image.new('RGB', (larg, alt), (0, 0, 0))
    luz = Image.new('RGB', im.size, (0, 0, 0))
    grande, menor = fonte('500-normal', int(210 * k)), fonte('400-normal', int(50 * k))
    def espacado(d, texto, f, y, vao, cor):
        w = sum(d.textlength(c, font=f) for c in texto) + vao * (len(texto) - 1)
        x = (larg - w) / 2
        for c in texto:
            d.text((x, y), c, font=f, fill=cor)
            x += d.textlength(c, font=f) + vao
    for alvo, cor1, cor2 in ((luz, (190, 120, 40), (120, 78, 30)), (im, (240, 214, 160), (205, 184, 146))):
        d = ImageDraw.Draw(alvo)
        espacado(d, 'LIO', grande, alt * .345, 58 * k, cor1)
        espacado(d, 'A VERDADE ESQUECIDA', menor, alt * .575, 15 * k, cor2)
    a, b = luz.filter(ImageFilter.GaussianBlur(46 * k)), luz.filter(ImageFilter.GaussianBlur(12 * k))
    from PIL import ImageChops
    ImageChops.add(ImageChops.add(im, a), b.point(lambda v: v // 3)).save(para)


def main():
    saida, onde = sys.argv[1], {}
    for bruto, log in zip(sys.argv[2::2], sys.argv[3::2]):
        for m in re.finditer(r'PLANO (\S+) (\d+) (\d+)', open(log, encoding='utf-8', errors='ignore').read()):
            onde[m[1]] = (int(m[2]), int(m[3]), bruto)
    larg, alt = map(int, subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries', 'stream=width,height', '-of', 'csv=p=0', bruto],
                                        capture_output=True, text=True).stdout.strip().split(',')[:2])
    pasta = os.path.dirname(os.path.abspath(saida))
    entra, filtro, textos = [], [], []
    dur, atual = 0.0, ''
    planos = [c for c in CORTE if c[0] in onde]
    for i, (nome, de, n, gama, cont, passa, dito) in enumerate(planos):
        a, b, bruto = onde[nome]
        n = min(n, b - a - de)
        entra += ['-ss', '%.4f' % ((a + de) / Q), '-t', '%.4f' % (n / Q), '-i', bruto]
        filtro.append('[%d:v]fps=%d,setpts=PTS-STARTPTS,scale=in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv444p,eq=gamma=%.2f:contrast=%.2f,settb=AVTB[p%d]' % (i, Q, gama, cont, i))
        s = n / Q
        if i == 0:
            atual, dur = 'p0', s
        elif passa:
            filtro.append('[%s][p%d]xfade=transition=fade:duration=%.3f:offset=%.4f,fps=%d,settb=AVTB[c%d]' % (atual, i, passa, dur - passa, Q, i))
            atual, dur = 'c%d' % i, dur + s - passa
        else:
            filtro.append('[%s][p%d]concat=n=2:v=1:a=0,fps=%d,settb=AVTB[c%d]' % (atual, i, Q, i))
            atual, dur = 'c%d' % i, dur + s
        if dito:
            textos.append((dito, dur - s + 1.0, dur - .5))
    titulo(larg, alt, os.path.join(pasta, 'titulo.png'))
    n = len(planos)
    entra += ['-loop', '1', '-t', '5.4', '-framerate', str(Q), '-i', os.path.join(pasta, 'titulo.png')]
    h = int(alt * FAIXA)
    filtro.append('[%s]fade=in:st=0:d=1.4,fade=out:st=%.3f:d=1.1,drawbox=0:0:iw:%d:black:fill,drawbox=0:ih-%d:iw:%d:black:fill[filme]' % (atual, dur - 1.1, h, h, h))
    atual = 'filme'
    for i, (dito, de, ate) in enumerate(textos):
        png = os.path.join(pasta, 'frase%d.png' % i)
        frase(dito, larg, alt, png)
        entra += ['-loop', '1', '-t', '%.3f' % (ate + .2), '-framerate', str(Q), '-i', png]
        filtro.append('[%d:v]format=rgba,fade=in:st=%.3f:d=0.7:alpha=1,fade=out:st=%.3f:d=0.6:alpha=1[t%d]' % (n + 1 + i, de, ate - .6, i))
        filtro.append("[%s][t%d]overlay=0:0:enable='between(t,%.3f,%.3f)':eof_action=pass[f%d]" % (atual, i, de, ate, i))
        atual = 'f%d' % i
    filtro.append('[%d:v]format=yuv444p,zoompan=z=1+0.00022*on:x=iw/2-(iw/zoom/2):y=ih/2-(ih/zoom/2):d=1:s=%dx%d:fps=%d,fade=in:st=0.3:d=1.5,fade=out:st=4.4:d=0.9,settb=AVTB[tit]' % (n, larg, alt, Q))
    filtro.append('[%s]format=yuv444p,fps=%d,settb=AVTB[fim];[fim][tit]concat=n=2:v=1:a=0,noise=alls=2:allf=t,format=yuv420p[v]' % (atual, Q))
    cmd = ['ffmpeg', '-y', '-v', 'error'] + entra + ['-filter_complex', ';'.join(filtro), '-map', '[v]', '-an', '-c:v', 'libx264', '-preset', 'slow',
                                                     '-crf', '21', '-color_range', 'tv', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-movflags', '+faststart', saida]
    r = subprocess.run(cmd, capture_output=True, text=True)
    print(r.stderr[-1500:] or 'pronto: %.1f s de filme e o título, %.1f MB' % (dur, os.path.getsize(saida) / 1e6))


main()
