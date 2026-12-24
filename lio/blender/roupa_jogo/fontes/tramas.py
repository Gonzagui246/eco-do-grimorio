# Trama dos tecidos (Poly Haven, CC0) para o jogo: R,G = relevo, B = claro e escuro do fio. Cinco quadros empilhados.   python tramas.py <pasta das texturas> <saida.png> [lado]
import sys,numpy as np; from PIL import Image
TX,SAI=sys.argv[1:3]; L=int(sys.argv[3]) if len(sys.argv)>3 else 1024
FA={'hessian_380':(.1573,.4681,4.1),'hessian_230':(.0090,.4150,3.72),'rough_linen':(.2400,.5580,3.2),'denim_fabric_03':(-.0150,.1920,4.42),'denim_fabric_06':(-.0190,.0460,5.5)}; Q=[]   # claro mínimo e máximo do fio; repetições por metro; Q=[]
lin=lambda x:np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4)
def red(x): return np.stack([np.asarray(Image.fromarray(x[...,k].astype('f'),'F').resize((L,L),Image.BOX)) for k in range(x.shape[-1])],-1)
for n,(a,b,rep) in FA.items():
    c=lin(np.asarray(Image.open(f'{TX}/{n}_cor.jpg').convert('RGB'),np.float32)/255); u=np.clip((c@np.array([.2126,.7152,.0722],'f')-a)/(b-a),0,1)[...,None]
    v=np.asarray(Image.open(f'{TX}/{n}_normal.jpg').convert('RGB'),np.float32)/127.5-1; h=np.asarray(Image.open(f'{TX}/{n}_alt.jpg').convert('L'),np.float32)/255
    k=.55*.0011*rep/1.15; gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5*h.shape[1]*k; gy=(np.roll(h,1,0)-np.roll(h,-1,0))*.5*h.shape[0]*k; print('  inclinação da altura',gx.std().round(3),gy.std().round(3),'do relevo',v[...,:2].std((0,1)).round(3)); v[...,0]-=gx; v[...,1]-=gy      # a altura do fio entra no relevo, como no Blender
    x=red(np.concatenate([v[...,:2],u],-1)); print(n,'claro médio',round(float(x[...,2].mean()),3),'relevo médio',x[...,:2].mean((0,1)).round(3),'desvio',x[...,:2].std((0,1)).round(3)); x[...,:2]-=x[...,:2].mean((0,1)); Q.append(np.clip(np.c_[x[...,:2]*127.5+127.5,x[...,2:]*255] if False else np.concatenate([x[...,:2]*127.5+127.5,x[...,2:]*255],-1),0,255).round().astype(np.uint8))
Image.fromarray(np.concatenate(Q,0)).save(SAI); print(SAI,np.concatenate(Q,0).shape)
