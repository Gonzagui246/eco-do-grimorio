# mãos novas (v5): malha do MakeHuman (CC0) subdividida, com veias, tendões, dobras das juntas, unhas e pelos, presas aos mesmos ossos dos dedos
from cintura import *
def pele_mao(tom):
    N=Nos('PeleMao'); co=N.at('rest'); s=N.at('junta_s','Fac'); mj=N.at('junta','Fac'); ve=N.at('veia','Fac'); un=N.at('unha','Fac'); lu=N.at('unha_s','Fac'); vm=N.at('rubor','Fac'); pa=N.at('palma','Fac'); T=np.array(tom); c=lambda k:(*np.clip(T*np.array(k),0,1),1)
    a=N.mix(N.faixa(N.ruido(co,60,5,.6),.32,.68),c((.90,.88,.86)),c((1.10,1.12,1.14))); a=N.mix(N.mat('MULTIPLY',vm,.62),a,c((1.12,.80,.72))); a=N.mix(N.mat('MULTIPLY',ve,.42),a,c((.74,.86,.98))); a=N.mix(N.mat('MULTIPLY',pa,.45),a,c((1.12,1.02,.98)))
    a=N.mix(N.faixa(N.ruido(co,240,3,.6),.62,.74,0,.30),a,c((.72,.60,.52))); onda=N.mat('SINE',N.mat('ADD',N.mat('MULTIPLY',s,2*np.pi/.00165),N.mat('MULTIPLY',N.ruido(co,300,4,.65),15.))); fun=N.mat('MULTIPLY',N.faixa(onda,-.15,-.95),mj); a=N.mix(N.mat('MULTIPLY',fun,.30),a,c((.55,.40,.33))); suj=N.faixa(N.ruido(co,34,5,.68),.50,.76,0,.46); a=N.mix(suj,a,c((.52,.44,.38))); a=N.mix(N.faixa(N.at('quina','Fac'),-.12,-.8,0,.55),a,c((.50,.36,.29)))
    ub=N.mix(N.faixa(N.ruido(co,300,3),.3,.7),c((1.10,1.18,1.20)),c((1.24,1.40,1.46))); ub=N.mix(N.faixa(lu,.80,.93),ub,c((1.45,1.75,1.75))); ub=N.mix(N.faixa(lu,.955,1.0,0,.8),ub,(.045,.032,.022,1)); a=N.mix(un,a,ub)
    N.aj(Base_Color=a,Roughness=N.mix(un,N.faixa(N.ruido(co,120,4),.3,.7,.46,.62),(.34,.34,.34,1)),Specular_IOR_Level=.42,Subsurface_Weight=.16,Subsurface_Scale=.0032); N.b.inputs['Subsurface Radius'].default_value=(1.,.36,.20)
    q=N.voro(co,1050,'DISTANCE_TO_EDGE'); nu=N.mat('SUBTRACT',1.,un); N.relevo([(N.mat('MULTIPLY',N.faixa(q,0,.22),nu),.00016,.55),(N.mat('MULTIPLY',N.ruido(co,380,4,.6),nu),.00030,.45),(N.mat('MULTIPLY',N.mat('MULTIPLY',onda,mj),nu),.00036,.50)]); return N.m
def monta_maos(S,arm,tom=(.318,.150,.096)):
    M=pele_mao(tom); J=lambda n:DM[IO[n]][:3,:3]@CB['R'][IO[n]][:3,3]+DM[IO[n]][:3,3]; Fq=np.array([list(f) for f in FC if len(f)==4]); matf=mat_fio('PeloMao',.0)
    for L,sg in(('Left',1),('Right',-1)):
        H=[n for n in OS if n.startswith(L) and any(k in n for k in('Hand','Thumb','Index','Middle','Ring','Little'))]; ih=[IO[n] for n in H]; m=BW[Fq][:,:,ih].sum(-1); W_,=[J(L+'Hand')]; k=(m.max(1)>.02)&((CBv[Fq].mean(1)[:,0]*sg)>0); F=Fq[k]; us=np.unique(F); mp=np.full(len(CBv),-1); mp[us]=np.arange(len(us)); o=malha('t',CBv[us],[tuple(int(mp[i]) for i in f) for f in F],S); B=BW[us]; js=np.where(B.max(0)>.003)[0]
        for j in js:
            g=o.vertex_groups.new(name=OS[j])
            for i in np.where(B[:,j]>.001)[0]: g.add([int(i)],float(B[i,j]),'REPLACE')
        s_=o.modifiers.new('s','SUBSURF'); s_.levels=3; e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=bpy.context.evaluated_depsgraph_get()); v=cos_(me); n=nor_(me); W=np.zeros((len(v),len(OS)))
        for i,x in enumerate(me.vertices):
            for g in x.groups: W[i,js[g.group]]=g.weight
        FF=np.array([list(p.vertices) for p in me.polygons]); bpy.data.objects.remove(o); bpy.data.meshes.remove(me); W/=np.maximum(W.sum(1,keepdims=True),1e-6); Kn=[J(L+f+'Proximal') for f in('Index','Middle','Ring','Little')]; lat=nor(Kn[0]-Kn[3]); ax=nor(Kn[1]-W_); do=nor(np.cross(ax,lat)); do=do*np.sign(do[0]*sg); nv=len(v); d=np.zeros(nv); at={a:np.zeros(nv) for a in('junta','junta_s','veia','unha','unha_s','rubor','palma')}; at['palma']=sm(-(n@do)-.1)
        dono=W.argmax(1); ded={}
        for f in('Index','Middle','Ring','Little','Thumb'):
            Q=[J(L+f+x) for x in(('Metacarpal','Proximal','Distal') if f=='Thumb' else('Proximal','Intermediate','Distal'))]; ids=[IO[L+f+x] for x in(('Metacarpal','Proximal','Distal') if f=='Thumb' else('Proximal','Intermediate','Distal'))]; mk=W[:,ids].sum(1); a3=nor(Q[2]-Q[1]); t0=(v[dono==ids[2]]-Q[2])@a3
            l=lat if f!='Thumb' else nor(np.cross(a3,do)); dz=nor(np.cross(a3,l)); 
            if f=='Thumb': pn=v[dono==ids[2]]; dz=nor(do*.55+nor(W_*0+(Q[2]-Kn[1]))*0+nor(np.cross(l,a3))*np.sign(np.cross(l,a3)@do)*.8); dz=nor(dz-a3*(dz@a3)); l=nor(np.cross(a3,dz))
            else: dz=dz*np.sign(dz@do) if abs(dz@do)>.15 else dz
            ded[f]=(Q,a3,l,dz,mk)
            for jn,(q0,q1,q2) in enumerate(((Q[0],Q[1],Q[2]),(Q[1],Q[2],Q[2]+a3*t0.max()))):          # dobras das juntas
                a=nor(nor(q1-q0)+nor(q2-q1)); s=(v-q1)@a; dd=nor(np.cross(a,l)); dd=dd*np.sign(dd@dz); od=n@dd; g=np.exp(-(s/(.0072 if jn==0 else .0052))**2)*mk*sm((od-.05)/.5); at['junta']=np.maximum(at['junta'],g); at['junta_s']=np.where(g>.02,s+q1.sum(),at['junta_s']); at['rubor']=np.maximum(at['rubor'],np.exp(-(s/.011)**2)*mk*sm((od+.1)/.6)*.9); gp=mk*sm((-od-.15)/.4); d-=.0007*np.exp(-(s/.0011)**2)*gp; at['junta']=np.maximum(at['junta'],.5*np.exp(-(s/.004)**2)*gp); d+=.0006*np.exp(-(s/.0075)**2)*mk*sm((od-.2)/.6)
            # unha
            p=(v-Q[2]); tt=p@a3; x=p@l; top=t0.max(); cu,lu=(.0062,.0072) if f=='Thumb' else (.0050-.0006*(f=='Little'),.0060-.0006*(f=='Little')); sc=top-.0012-lu; r=(np.abs((tt-sc)/lu)**3.2+np.abs(x/cu)**3.2)**(1/3.2); cima=(dono==ids[2])&((n@dz)>.12); u=np.where(cima,sm((1.03-r)/.07),0); at['unha']=np.maximum(at['unha'],u); at['unha_s']=np.where(u>0,np.clip((tt-sc)/(2*lu)+.5,0,1),at['unha_s']); d+=np.where(cima,.00035*sm((1.02-r)/.10)-.00055*np.exp(-((r-1.10)/.075)**2)*((tt-sc)<lu*.75),0); at['rubor']=np.maximum(at['rubor'],sm((tt-top+.014)/.012)*(dono==ids[2])*.8)
        # tendões e veias no dorso
        dor=sm((n@do-.15)/.5)*W[:,[IO[L+'Hand']]+[IO[L+f+'Proximal'] for f in('Index','Middle','Ring','Little')]].sum(1); pr=lambda p:p-np.outer((p-W_)@do,do); vp=pr(v)
        def linha(P):
            m_=np.full(nv,9.); P=pr(np.asarray(P))
            for a,b in zip(P[:-1],P[1:]): ab=b-a; t=np.clip(((vp-a)@ab)/(ab@ab),0,1); m_=np.minimum(m_,np.linalg.norm(vp-a-t[:,None]*ab,axis=1))
            return m_
        for i,kn in enumerate(Kn): w0=W_+lat*(.007-.0045*i); q=((v-W_)@ax)/np.linalg.norm(Kn[1]-W_); d+=.0011*np.exp(-(linha([w0,kn])/.0024)**2)*dor*sm((q-.15)/.3)*sm((1.12-q)/.2); d+=.0010*np.exp(-(np.linalg.norm(v-kn-do*.008,axis=1)/.0085)**2)*dor; at['rubor']=np.maximum(at['rubor'],np.exp(-(np.linalg.norm(vp-pr(kn[None]),axis=1)/.0105)**2)*dor)
        comp=np.linalg.norm(Kn[1]-W_); lg=np.linalg.norm(Kn[0]-Kn[3])*.5; cen=(Kn[0]+Kn[3])/2; hv=lambda u,w:W_+ax*u*comp+lat*w*lg*(.55+.45*u); r=np.random.default_rng(7 if sg>0 else 9)
        for cam_,la,am in(([(.02,.35),(.22,.22),(.42,.30),(.66,.52),(.98,.52)],.0017,.00095),([(.42,.30),(.58,.05),(.80,-.02),(1.02,.04)],.0014,.00075),([(.08,-.45),(.30,-.62),(.52,-.50),(.78,-.62),(1.0,-.55)],.0015,.0008),([(.58,.05),(.52,-.22),(.52,-.50)],.0012,.0006),([(.05,.85),(.30,.95),(.55,1.05)],.0014,.0006)):
            P=[hv(u+r.normal(0,.012),w+r.normal(0,.04)) for u,w in cam_]; q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.array(P),axis=0),axis=1))]; xx=np.linspace(0,q[-1],40); P=np.stack([PI(q,np.array(P)[:,c])(xx) for c in range(3)],1); g=np.exp(-(linha(P)/la)**2)*dor; d+=am*g; at['veia']=np.maximum(at['veia'],g)
        E=arestas(FF); v=v+n*d[:,None]; Wq=quant(W); o=malha('Mao'+L,volta(v,Wq),[tuple(int(i) for i in f) for f in FF],S); me=o.data; kq=(curvatura(v,E,6)*n).sum(1); at['quina']=np.clip(kq/.0006,-1,1)
        for a,x in at.items(): me.attributes.new(a,'FLOAT','POINT').data.foreach_set('value',x.astype('f'))
        me.attributes.new('rest','FLOAT_VECTOR','POINT').data.foreach_set('vector',v.astype('f').ravel()); me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool)); me.materials.append(M); poe_pesos(o,Wq,arm); np.savez(RAIZ+f'cam_Mao{L}.npz',v=v,f=FF)
        # pelos curtos no dorso e nas primeiras falanges
        r=np.random.default_rng(21); peso=dor*sm((n@do-.3)/.4)+sum(W[:,IO[L+f+'Proximal']]*sm((n@ded[f][3]-.5)/.3) for f in('Index','Middle','Ring','Little'))*.8; pf=peso[FF].mean(1); i=r.choice(len(FF),520,p=pf/pf.sum()); p=v[FF[i]].mean(1); nn=n[FF[i,0]]; t=nor(ax+lat*-.35+r.normal(0,.22,(520,3))); t=nor(t-nn*(t*nn).sum(1,keepdims=True)); Lh=.0085*r.gamma(6,.166,520)[:,None]; A=Fios(3); A.junta(bez3(p-nn*.0004,p+t*Lh*.3+nn*Lh*.28,p+t*Lh*.7+nn*Lh*.30,p+t*Lh+nn*Lh*.16,6),r.uniform(.000025,.000045,520),np.array((.055,.042,.035))*r.uniform(.7,1.4,(520,1)),FF[i,0],.3); A.objeto(S,f'Mao{L}Pelos',Wq,arm,matf)
