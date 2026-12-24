"""Junta os planos da demonstração das armas (testes/trailer.gd, LUTAS), cada um com o número e o nome no canto.
python testes/monta_luta.py bruto.avi log.txt saida.mp4"""
import re, subprocess, sys
bruto, log, saida = sys.argv[1:4]
NOMES = {'c1': 'Cajado, sequência leve, de costas', 'c2': 'Cajado, a mesma sequência, de lado', 'c3': 'Cajado, golpe forte, estocada e três agulhas',
         'c4': 'Cajado, corte que sobe e queda', 'c5': 'Cajado, feitiço leve: meia-lua de brasa', 'c6': 'Cajado, feitiço pesado: ruptura',
         'm1': 'Mãos, sequência leve, de costas', 'm2': 'Mãos, a mesma sequência, de lado', 'm3': 'Mãos, punho que ergue e punhos no chão',
         'm4': 'Mãos, feitiço leve: rajada', 'm5': 'Mãos, feitiço pesado: explosão', 'm6': 'Mãos, explosão, de costas'}
planos = [(m[0], int(m[1]), int(m[2])) for m in re.findall(r'PLANO (\S+) (\d+) (\d+)', open(log, encoding='utf-8', errors='ignore').read())]
ordem = sys.argv[4].split(',') if len(sys.argv) > 4 else [p[0] for p in planos]
planos = [next(p for p in planos if p[0] == n) for n in ordem]
f = []
for i, (n, a, b) in enumerate(planos):
    t = '%d. %s' % (i + 1, NOMES[n])
    f.append("[0:v]trim=start_frame=%d:end_frame=%d,setpts=PTS-STARTPTS,scale=in_range=full:out_range=tv,format=yuv420p,"
             "drawtext=fontfile='C\\:/Windows/Fonts/segoeui.ttf':text='%s':x=60:y=h-88:fontsize=34:fontcolor=white@0.88:shadowcolor=black@0.7:shadowx=2:shadowy=2[v%d]" % (a, b, t.replace(':', '\\:'), i))
f.append(''.join('[v%d]' % i for i in range(len(planos))) + 'concat=n=%d:v=1:a=0[o]' % len(planos))
subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', bruto, '-filter_complex', ';'.join(f), '-map', '[o]', '-r', '30', '-c:v', 'libx264', '-crf', '22', '-maxrate', '14M', '-bufsize', '20M', '-preset', 'medium',
                '-color_range', 'tv', '-movflags', '+faststart', saida], check=True)
print(saida)
