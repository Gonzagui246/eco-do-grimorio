"""Junta os quadros prontos num vídeo, com o próprio Blender.
blender -b --python video.py -- quadros=<pasta dos .png> video=<arquivo.mp4> fps=24"""
import sys,os,bpy
ar=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]; op=dict(a.split('=',1) for a in ar); d=op['quadros']; L=sorted(x for x in os.listdir(d) if x.endswith('.png') and x[:4].isdigit())
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; q=S.sequence_editor_create(); i=bpy.data.images.load(os.path.join(d,L[0])); W,H=i.size
s=q.strips.new_image(name='cena',filepath=os.path.join(d,L[0]),channel=1,frame_start=1); [s.elements.append(x) for x in L[1:]]; s.frame_final_duration=len(L)
r=S.render; r.resolution_x,r.resolution_y,r.resolution_percentage=W,H,100; r.fps=int(op.get('fps',24)); S.frame_start,S.frame_end=1,len(L); S.view_settings.view_transform='Standard'; r.use_sequencer=True; f=r.image_settings
if hasattr(f,'media_type'): f.media_type='VIDEO'
f.file_format='FFMPEG'; g=r.ffmpeg; g.format='MPEG4'; g.codec='H264'; g.constant_rate_factor=op.get('qualidade','PERC_LOSSLESS'); g.ffmpeg_preset='BEST'; g.audio_codec='NONE'; r.filepath=op['video']; bpy.ops.render.render(animation=True); print('LN video',op['video'],len(L),'quadros',W,H)
