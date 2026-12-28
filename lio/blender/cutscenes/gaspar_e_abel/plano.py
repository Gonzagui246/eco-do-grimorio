"""Lê e confere o arquivo de uma cena (cenas/*.json). O arquivo vem da variável CENA. Regras e exemplos em GUIA_CENA.md."""
import json,os
AQUI=os.path.dirname(os.path.abspath(__file__)); FPS=24
CAMPOS={'plano','nome','segundos','pessoas','tempos','camera','fala','nota','cajado'}; PES={'x','magia','atraso','grisalho','aparece','maos','pega','olhar'}; OLHARES=('frente','baixo','longe')
class Erro(Exception): pass
def confere(d):
    e=[]; num=lambda v:isinstance(v,(int,float)) and not isinstance(v,bool)
    def faixa(v,a,b,q):
        if not num(v) or not a<=v<=b: e.append(f'{q}: precisa ser um número entre {a} e {b} (veio {v!r})'); return False
        return True
    def par(v,q,dura):
        if not isinstance(v,list) or len(v)!=2 or not all(map(num,v)) or v[0]<0 or v[1]>T or v[1]-v[0]<dura: e.append(f'{q}: precisa de [começa, termina] em segundos, entre 0 e {T}, com pelo menos {dura} s')
    if not isinstance(d,dict): raise Erro('o arquivo precisa ser um objeto JSON')
    for k in set(d)-CAMPOS: e.append(f'campo desconhecido: {k}')
    faixa(d.get('plano'),1,99,'plano'); ok=faixa(d.get('segundos'),2,15,'segundos'); T=d['segundos'] if ok else 15
    if not isinstance(d.get('nome'),str) or not d['nome'].strip(): e.append('nome: falta o título da cena')
    p=d.get('pessoas'); p=p if isinstance(p,dict) else {}
    if set(p)!={'gaspar','abel'}: e.append('pessoas: precisa ter exatamente gaspar e abel (use "aparece": false para esconder)')
    for n,x in p.items():
        if not isinstance(x,dict): e.append(f'pessoas.{n}: precisa ser um objeto'); continue
        for k in set(x)-PES: e.append(f'pessoas.{n}: campo desconhecido {k}')
        m=x.get('maos',0); seg=m in(1,2) and not isinstance(m,bool)
        if m not in(0,1,2) or isinstance(m,bool): e.append(f'pessoas.{n}.maos: precisa ser 0, 1 ou 2 (mãos no cajado)')
        if seg and 'cajado' not in d: e.append(f'pessoas.{n}.maos: falta o campo cajado na cena (use "cajado": {{}})')
        if seg and x.get('magia',True): e.append(f'pessoas.{n}: quem segura o cajado precisa de "magia": false')
        if seg and not x.get('aparece',True): e.append(f'pessoas.{n}: quem segura o cajado precisa aparecer')
        a,b=(.46,.54) if seg else (.6,4); faixa(x.get('x'),*((-b,-a) if n=='gaspar' else (a,b)),f'pessoas.{n}.x'+(' (segurando o cajado)' if seg else '')); faixa(x.get('atraso',0),0,2,f'pessoas.{n}.atraso')
        for k in('magia','grisalho','aparece'):
            if not isinstance(x.get(k,True),bool): e.append(f'pessoas.{n}.{k}: precisa ser true ou false')
        if x.get('olhar','frente') not in OLHARES: e.append(f'pessoas.{n}.olhar: precisa ser frente, baixo ou longe')
        if 'olhar' in x and not seg: e.append(f'pessoas.{n}.olhar: só existe para quem segura o cajado')
        if 'pega' in x:
            if not seg: e.append(f'pessoas.{n}.pega: só existe com maos 1 ou 2')
            par(x['pega'],f'pessoas.{n}.pega',.8)
    if 'cajado' in d:
        k=d['cajado']; S_=[x for x in p.values() if isinstance(x,dict) and x.get('maos',0) in(1,2)]
        if not isinstance(k,dict): e.append('cajado: precisa ser um objeto, como {} ou {"racha": [3, 5]}'); k={}
        for j in set(k)-{'racha'}: e.append(f'cajado: campo desconhecido {j}')
        if 'racha' in k: par(k['racha'],'cajado.racha',.5)
        if not S_: e.append('cajado: alguém precisa segurar (maos 1 ou 2 em gaspar ou abel)')
        elif all('pega' in x for x in S_): e.append('cajado: alguém precisa segurar desde o começo; tire o campo pega de um dos dois')
        if 'racha' in k and any(x.get('maos')==2 for x in S_): e.append('cajado.racha: a linha corre entre as mãos, então cada um segura com uma só (maos 1)')
    t=d.get('tempos'); t=t if isinstance(t,dict) else {}
    for k in set(t)-{'ergue','olha','desce'}: e.append(f'tempos: ação desconhecida {k}')
    def lista(k,n,a):
        v=t.get(k)
        if v is None: return None
        if not isinstance(v,list) or len(v)!=n or not all(map(num,v)) or any(y<=x for x,y in zip(v,v[1:])) or v[0]<a or v[-1]>T+5: e.append(f'tempos.{k}: precisa de {n} números crescentes, em segundos, entre {a} e {T}'); return None
        return v
    er=lista('ergue',2,-2) if 'ergue' in t else [-1.96,-.42]; lista('olha',4,0); de=lista('desce',2,0)
    if er and de and de[0]<er[1]+.3: e.append('tempos.desce precisa começar depois que a mão terminou de erguer')
    if er and er[1]-er[0]<.8 or de and de[1]-de[0]<.8: e.append('erguer e descer a mão precisam durar pelo menos 0.8 s')
    if any(k in t for k in('ergue','desce')) and all(isinstance(x,dict) and x.get('maos',0) for x in p.values()): e.append('tempos.ergue e tempos.desce não valem quando os dois seguram o cajado')
    c=d.get('camera'); c=c if isinstance(c,list) else []
    if not 1<=len(c)<=5: e.append('camera: precisa de 1 a 5 posições')
    u=-1
    for i,k in enumerate(c):
        q=f'camera[{i}]'
        if not isinstance(k,dict) or set(k)!={'t','de','para','lente'}: e.append(f'{q}: precisa ter t, de, para e lente'); continue
        if faixa(k['t'],0,T,q+'.t'):
            if k['t']<=u: e.append(f'{q}.t: os tempos precisam crescer')
            u=k['t']
        faixa(k['lente'],24,120,q+'.lente')
        for n,F in(('de',((-7,7),(-14,-1),(.25,7))),('para',((-5,5),(-1,8),(0,5)))):
            v=k[n]
            if not isinstance(v,list) or len(v)!=3: e.append(f'{q}.{n}: precisa de [x, y, altura]'); continue
            for j,(z,(a,b)) in enumerate(zip(v,F)): faixa(z,a,b,f'{q}.{n}[{j}]')
    if e: raise Erro('\n'.join('- '+x for x in e))
    return d
def smooth(a,b,x): t=min(max((x-a)/max(b-a,1e-3),0),1); return t*t*t*(t*(6*t-15)+10)
CENA=os.environ.get('CENA',os.path.join(AQUI,'cenas','plano04.json')); PL=confere(json.load(open(CENA,encoding='utf-8')))
q=lambda v:[round(x*FPS) for x in v]; LONGE=10**6
N=round(PL['segundos']*FPS); GENTE=[PL['pessoas'][k] for k in('gaspar','abel')]; ATRASO=[round(p.get('atraso',0)*FPS) for p in GENTE]
_t=PL.get('tempos',{}); ERGUE=q(_t.get('ergue',[-1.96,-.42])); OLHA=q(_t['olha']) if _t.get('olha') else [LONGE,LONGE+99,LONGE+199,LONGE+299]; CAI=q(_t['desce']) if _t.get('desce') else [LONGE,LONGE+99]; MAGIA=[p.get('magia',True) and p.get('aparece',True) for p in GENTE]
CAJADO=PL.get('cajado'); MAOS=[p.get('maos',0) for p in GENTE]; PEGA=[q(p['pega']) if p.get('pega') else None for p in GENTE]; RACHA=q(CAJADO['racha']) if CAJADO and CAJADO.get('racha') else None
ALT_CAJADO=1.08                                            # altura do ponto da pegada (origem do modelo): a base encosta no chão
def altura_mao(quem,qual):
    """altura de cada mão no cajado. qual=0 é a mão do lado da câmera, 1 a outra"""
    return ((1.40,1.17),(1.285,1.055))[quem][qual] if max(MAOS)==2 else (1.36,1.08)[quem]
def camera_em(f):
    """posição, alvo e lente da câmera no quadro f"""
    K=PL['camera']; t=f/FPS
    if t<=K[0]['t'] or len(K)==1: return K[0]['de'],K[0]['para'],K[0]['lente']
    for a,b in zip(K,K[1:]):
        if t<=b['t']: u=(t-a['t'])/(b['t']-a['t']); u=.85*smooth(0,1,u)+.15*u; m=lambda x,y:[i+(j-i)*u for i,j in zip(x,y)]; return m(a['de'],b['de']),m(a['para'],b['para']),a['lente']+(b['lente']-a['lente'])*u
    return K[-1]['de'],K[-1]['para'],K[-1]['lente']
LONJURA=max(sum(x*x for x in(k['de'][0],k['de'][1],k['de'][2]-1.35))**.5 for k in PL['camera'])      # da câmera mais afastada até as mãos: regula a névoa
def chave_atuacao():
    """o que obriga a simular o pano de novo"""
    return json.dumps([N,ERGUE,OLHA,CAI,ATRASO]+([MAOS,PEGA,[[p['x'],p.get('olhar')] for p in GENTE]] if CAJADO is not None else []))
