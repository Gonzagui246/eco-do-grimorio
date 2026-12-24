# constrói uma peça da roupa v5 em arquivo próprio.  uso: peca.py <peca>  ->  pt_<peca>.blend
from traje import *; import time; T0=time.time(); PECA=sys.argv[1]
bpy.ops.wm.open_mainfile(filepath=RAIZ+'base_pecas.blend'); S=bpy.context.scene; arm=bpy.data.objects['Esqueleto']; antes=set(bpy.data.objects)
if PECA=='capuz': import capuz_fim; capuz_fim.monta_capuz(S,arm)
elif PECA=='saias': import tunica_fim; tunica_fim.monta_tunica(S,arm,('saia','forro','galao'))
elif PECA=='tronco': import tunica_fim; tunica_fim.monta_tunica(S,arm,('tronco','camisa','galao'))
elif PECA=='mangas': import tunica_fim; tunica_fim.monta_tunica(S,arm,('mangas','curtas'))
else:
    _=0
    import importlib; m,_,f=PECA.partition('.'); getattr(importlib.import_module(m),'monta_'+(f or m))(S,arm)
nv=set(bpy.data.objects)-antes; bpy.data.libraries.write(RAIZ+f'pt_{PECA}.blend',nv,fake_user=False,compress=False); print('PECA',PECA,len(nv),sorted(o.name for o in nv),round(time.time()-T0,1),'s')
