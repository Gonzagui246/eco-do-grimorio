"""Fábrica de cenas. Trabalha sozinha: escreve a cena (modelo gratuito), confere, simula o pano, tira a foto, espera o ok e renderiza.
fabrica.py vigia | nova | muda | aprova | uma      (opção cpu: sem placa)
fabrica.py nova --direto "descrição": escreve e já manda para o vídeo final, sem esperar o ok da foto"""
import sys,os,json,glob,hashlib,shutil,subprocess,time,re,tempfile,socket
from concurrent.futures import ThreadPoolExecutor
A=os.path.dirname(os.path.abspath(__file__)); SAI=os.path.join(A,'saida'); os.makedirs(SAI,exist_ok=True); GPU=[] if 'cpu' in sys.argv else ['gpu=1']; PY=[sys.executable,'-X','utf8']
MODELOS=['opencode/deepseek-v4.1-flash-free','opencode/hy4-flash-free']
def diz(*a):
    t=time.strftime('%d/%m %H:%M ')+' '.join(map(str,a)); print(t,flush=True); open(os.path.join(SAI,'diario.txt'),'a',encoding='utf-8').write(t+'\n')
def roda(cena,*a,env=None):
    with open(os.path.join(SAI,'detalhes.txt'),'a',encoding='utf-8') as L: r=subprocess.run([*PY,*a],cwd=A,env={**os.environ,'CENA':cena},stdout=L,stderr=L)
    if r.returncode: raise RuntimeError(f'{a[0]} parou (código {r.returncode}); ver saida/detalhes.txt')
def le(c): return json.load(open(c,encoding='utf-8'))
def confere(c):
    r=subprocess.run([*PY,'-c','import plano'],cwd=A,env={**os.environ,'CENA':c},capture_output=True,text=True,encoding='utf-8'); return '' if r.returncode==0 else r.stderr.strip().split('Erro: ')[-1]
def sinal(d): return hashlib.sha1((json.dumps({k:v for k,v in d.items() if k not in('nota','fala','nome')},sort_keys=True)).encode()).hexdigest()[:8]
class Cena:
    def __init__(s,arq): s.arq=arq; s.d=le(arq); s.id=sinal(s.d); s.n=int(s.d['plano']); s.p=os.path.join(SAI,f'plano{s.n:02d}'); s.foto=os.path.join(s.p,f'foto_{s.id}.jpg'); s.video=os.path.join(s.p,f'video_{s.id}.mp4'); s.ok=os.path.join(s.p,f'aprovado_{s.id}'); s.erro=os.path.join(s.p,f'erro_{s.id}.txt'); s.t=os.path.join(s.p,'trabalho_'+s.id); s.nome=f"plano {s.n} ({s.d['nome']})"
def cenas():
    r=[]
    for a in sorted(glob.glob(os.path.join(A,'cenas','*.json'))):
        try: r.append(Cena(a))
        except Exception as e: diz('Arquivo com defeito, pulei:',os.path.basename(a),e)
    return r
def memoria_livre(): return int((re.findall(r'\d+',subprocess.run(['nvidia-smi','--query-gpu=memory.free','--format=csv,noheader,nounits'],capture_output=True,text=True).stdout) or [0])[0])
def blender_aberto(): return os.name=='nt' and 'blender' in subprocess.run(['tasklist'],capture_output=True,text=True,errors='replace').stdout.lower()
def espera_placa():
    """a placa pode estar com um jogo aberto ou com outro render"""
    if not GPU or not shutil.which('nvidia-smi'): return
    avisou=False; T=time.time()
    while True:
        for _ in range(45):                                  # 90 s seguidos livre: outro render tem pausas entre os quadros
            v=[int(x) for x in re.findall(r'\d+',subprocess.run(['nvidia-smi','--query-gpu=utilization.gpu,memory.used','--format=csv,noheader,nounits'],capture_output=True,text=True).stdout)[:2]] or [0,0]
            if v[0]>35 or v[1]>2500: break
            time.sleep(2)
        else: return
        # programa comum aberto (papel de parede, jogo parado) não segura a fila para sempre; outro Blender, sim
        if time.time()-T>1800 and memoria_livre()>3300 and not blender_aberto(): diz('A placa segue em uso por outro programa, mas cabe. Vou renderizar junto, mais devagar.'); return
        if not avisou: diz('A placa está ocupada. Espero ela ficar livre.'); avisou=True
        time.sleep(180)
def pano(c):
    r=subprocess.run([*PY,'-c','import plano;print(plano.chave_atuacao())'],cwd=A,env={**os.environ,'CENA':c.arq},capture_output=True,text=True).stdout; d=os.path.join(SAI,'pano_'+hashlib.sha1(r.encode()).hexdigest()[:8]); os.makedirs(d,exist_ok=True)      # cenas com a mesma atuação dividem o pano
    falta=[q for q in(0,1) if not os.path.exists(f'{d}/sim{q}.npz')]
    if falta:
        diz(c.nome,'- simulando o pano')
        def f(q): roda(c.arq,'sim.py',str(q),f'{d}/tmp{q}.npz'); os.replace(f'{d}/tmp{q}.npz',f'{d}/sim{q}.npz')
        with ThreadPoolExecutor(2) as x: list(x.map(f,falta))
    return d
def tira_foto(c):
    import cv2,numpy as np
    os.makedirs(c.p,exist_ok=True); s=pano(c); N=round(c.d['segundos']*24); F=sorted({max(1,round(N*k)) for k in(.08,.5,.92)}); espera_placa(); diz(c.nome,'- tirando a foto'); t=c.t+'_foto'
    roda(c.arq,'cena.py','quadros='+','.join(map(str,F)),'res=1440x640','am=24','pula=1','sim='+s,'saida='+t+'/cru',*GPU); roda(c.arq,'acaba.py',t+'/cru',t+'/pronto')
    I=[cv2.imdecode(np.fromfile(f'{t}/pronto/p_{f:04d}.png',np.uint8),1) for f in F]; cv2.imencode('.jpg',np.vstack(I),[1,90])[1].tofile(c.foto); shutil.rmtree(t); diz(c.nome,'- FOTO PRONTA, espera o seu ok:',c.foto)
def final(c):
    import imageio_ffmpeg
    if not os.path.exists(c.foto): tira_foto(c)
    s=pano(c); espera_placa(); T=time.time(); p=lambda x:os.path.join(c.t,x); q=['res=1920x854','pula=1','sim='+s,*GPU]; diz(c.nome,'- render final: cenário e personagens'); roda(c.arq,'cena.py','camada=base','passo=2','am=48','saida='+p('base'),*q); diz(c.nome,'- render final: magia'); roda(c.arq,'cena.py','camada=magia','am=96','saida='+p('magia'),*q)
    diz(c.nome,'- juntando e colorindo'); roda(c.arq,'junta.py',p('base'),p('magia'),p('junto')); roda(c.arq,'acaba.py',p('junto'),p('pronto'))
    if subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-v','error','-y','-framerate','24','-i',p('pronto/p_%04d.png'),'-c:v','libx264','-crf','15','-pix_fmt','yuv420p',p('v.mp4')]).returncode: raise RuntimeError('não consegui montar o vídeo')
    os.replace(p('v.mp4'),c.video); shutil.rmtree(c.t); diz(c.nome,f'- VÍDEO PRONTO em {(time.time()-T)/60:.0f} min:',c.video)
def passada():
    """faz uma coisa e devolve True; False quando não há nada a fazer. Vídeo aprovado passa na frente de foto nova"""
    C=[c for c in cenas() if not os.path.exists(c.erro) and not os.path.exists(c.video)]
    for faz,L in((final,[c for c in C if os.path.exists(c.ok)]),(tira_foto,[c for c in C if not os.path.exists(c.foto) and not os.path.exists(c.ok)])):
        for c in L:
            try:
                e=confere(c.arq)
                if e: raise RuntimeError(e)
                faz(c)
            except Exception as e: os.makedirs(c.p,exist_ok=True); open(c.erro,'w',encoding='utf-8').write(str(e)); diz(c.nome,'- PAROU:',e)
            return True
    return False
def opencode():
    o=os.environ.get('OPENCODE') or shutil.which('opencode')
    if not o:
        for k in(os.environ.get('FERRAMENTAS',''),r'D:\Jogo Mago\Ferramentas'):
            a=os.path.join(k,'ambiente.ps1')
            if os.name=='nt' and os.path.exists(a): o=subprocess.run(['powershell','-NoProfile','-ExecutionPolicy','Bypass','-Command',f"& {{ . '{a}'; $env:OPENCODE }}"],capture_output=True,text=True).stdout.strip() or None
            if o: break
    if not o: sys.exit('Não achei o OpenCode neste computador.')
    return o
def escreve(pedido,antiga=None):
    """o modelo gratuito só devolve texto; quem grava e confere é a fábrica"""
    o=opencode(); erro=''; usadas=sorted(c.n for c in cenas())
    with tempfile.TemporaryDirectory() as d:
        for i in range(6):
            t=open(os.path.join(A,'GUIA_CENA.md'),encoding='utf-8').read()+f'\n\n# Pedido do Guilherme\n\n{pedido}\n'
            t+=f'\n# Cena atual, para mudar só o que ele pediu\n\n{json.dumps(antiga,ensure_ascii=False,indent=1)}\n' if antiga else f'\nNúmeros de plano já usados: {usadas}. Se ele não disser o número, use {max(usadas or [0])+1}.\n'
            if erro: t+=f'\n# Sua resposta anterior foi recusada. Corrija:\n\n{erro}\n'
            open(os.path.join(d,'pedido.md'),'w',encoding='utf-8').write(t); m=MODELOS[i//2%len(MODELOS)]; print(f'Tentativa {i+1} com {m}...',flush=True)
            try: r=subprocess.run([o,'run','--pure','--agent','plan','--model',m,'--dir',d,'Leia o arquivo pedido.md e responda somente com o JSON da cena, sem criar arquivos.'],cwd=d,capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=600,stdin=subprocess.DEVNULL).stdout
            except subprocess.TimeoutExpired: erro='Demorou demais.'; continue
            r=re.sub(r'\x1b\[[0-9;]*m','',r); j=None
            for k in [x.start() for x in re.finditer(r'\{',r)]:
                try: v,_=json.JSONDecoder().raw_decode(r[k:])
                except ValueError: continue
                if isinstance(v,dict) and 'camera' in v: j=v; break
            if j is None: erro='Não veio um JSON com a cena.'; continue
            if j.get('nao_da'): print('\nEsta cena pede uma peça que ainda não existe:',j['nao_da']); return None
            tmp=os.path.join(d,'cena.json'); json.dump(j,open(tmp,'w',encoding='utf-8'),ensure_ascii=False,indent=2); erro=confere(tmp)
            if not erro and antiga and j['plano']!=antiga['plano']: erro='O número do plano não pode mudar.'
            if not erro and not antiga and j['plano'] in usadas: erro=f"O plano {j['plano']} já existe."
            if not erro: a=os.path.join(A,'cenas',f"plano{int(j['plano']):02d}.json"); shutil.copy(tmp,a+'.tmp'); os.replace(a+'.tmp',a); return a
    print('\nOs modelos gratuitos não conseguiram agora. Tente mais tarde ou escreva o pedido de outro jeito.\nÚltimo motivo:',erro); return None
def escolhe(L,q):
    if not L: print('Nada aqui por enquanto.'); return None
    for i,c in enumerate(L): print(f'  {i+1}. {c.nome}')
    r=input(q+' (número, ou Enter para sair): ').strip(); return L[int(r)-1] if r.isdigit() and 0<int(r)<=len(L) else None
def abre(x):
    if os.name=='nt': os.startfile(x)
def main():
    L=[a for a in sys.argv[1:] if a!='cpu' and not a.startswith('--')]; m=L[0] if L else 'vigia'; TXT=L[1:]
    if m in('vigia','uma'):
        T=socket.socket()
        try: T.bind(('127.0.0.1',47613))
        except OSError: sys.exit('A fábrica já está ligada em outra janela.')
        if m=='uma': passada(); return
        diz('Fábrica ligada. Pode minimizar esta janela.')
        while True:
            if not passada(): time.sleep(20)
    elif m=='nova':
        a=escreve(' '.join(TXT) or input('Descreva a cena: '))
        if a and '--direto' in sys.argv: c=Cena(a); os.makedirs(c.p,exist_ok=True); open(c.ok,'w').close(); diz(c.nome,'- escrita pelo agente; vai direto para o vídeo final')
        if a: print('Cena escrita:',a,'\nCom a fábrica ligada, a foto sai sozinha.')
    elif m=='muda':
        c=escolhe(cenas(),'Qual cena mudar?')
        if c and escreve(input('O que mudar? '),c.d): print('Mudança feita. A foto nova sai sozinha.')
    elif m=='aprova':
        c=escolhe([c for c in cenas() if os.path.exists(c.foto) and not os.path.exists(c.ok)],'Qual foto você quer ver?')
        if c:
            abre(c.foto)
            if input('Aprovar e fazer o vídeo final? (s/n): ').strip().lower()=='s': open(c.ok,'w').close(); print('Aprovada. O vídeo sai sozinho.')
if __name__=='__main__': main()
