# Texturas da qualidade Baixa: as mesmas cores do rosto em 4K juntadas em pontos maiores (1024), com os poros e as rugas do relevo pintados na cor.
# Uso: python leve.py <pasta das texturas: assets/characters/lio/rosto>      (numpy e Pillow)
import sys,os,numpy as np
from PIL import Image
P=sys.argv[1]; L=lambda n:np.asarray(Image.open(os.path.join(P,n+'.png')).convert('RGB'),np.float32)/255
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); srgb=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.clip(c,0,1)**(1/2.4)-.055)
def junta(a,k): h,w=a.shape[0]//k*k,a.shape[1]//k*k; return a[:h,:w].reshape(h//k,k,w//k,k,-1).mean((1,3))
def grava(n,a): Image.fromarray(np.round(np.clip(a,0,1)*255).astype(np.uint8)).save(os.path.join(P,n+'_leve.png')); print(n,a.shape)
c=lin(L('rosto_cor')); n=L('rosto_normal')*2-1
# fundo de poro ou ruga: onde o relevo se fecha (divergência da normal, negativa no fundo), em duas larguras
def fundo(n,k): m=junta(n,k); d=np.gradient(m[...,0],axis=1)-np.gradient(m[...,1],axis=0); d=d/k; return np.asarray(Image.fromarray(d.astype(np.float32)).resize((n.shape[1],n.shape[0]),Image.BICUBIC))
f=fundo(n,2)*1.0+fundo(n,4)*1.6; f=f/np.percentile(np.abs(f),99); s=np.clip(1+np.clip(f,-1,1)*.16,.7,1.2)
grava('rosto_cor',srgb(junta(c*s[...,None],4)))
m=junta(n,4); m/=np.maximum(np.linalg.norm(m,axis=-1,keepdims=True),1e-6); grava('rosto_normal',m*.5+.5); grava('rosto_mapa',junta(L('rosto_mapa'),2)); grava('olho_cor',srgb(junta(lin(L('olho_cor')),4)))
